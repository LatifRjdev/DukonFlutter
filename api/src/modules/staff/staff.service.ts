import {
  Injectable,
  NotFoundException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { randomBytes } from 'crypto';
import {
  COUNTED_SALE_STATUSES,
  netRevenue,
} from '../../common/finance/net-sales';
import { PrismaService } from '../../prisma/prisma.service';
import { AuditLogService } from '../../common/audit/audit-log.service';
import { CreateStaffDto } from './dto/create-staff.dto';
import { UpdateStaffDto } from './dto/update-staff.dto';
import { Prisma, StaffRole } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { checkStaffPermission } from '../../common/guards/permission-check.helper';
import { assertWithinPlanLimit } from '../../common/guards/plan-limit.helper';
import { InviteService } from '../auth/invite.service';

const STAFF_USER = {
  select: {
    id: true,
    name: true,
    phone: true,
    avatar: true,
    invitePending: true,
  },
};

@Injectable()
export class StaffService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditLogService,
    private invites: InviteService,
  ) {}

  async create(storeId: string, dto: CreateStaffDto) {
    // F2.1: enforce plan-limit. OWNER staff row is auto-created with the
    // store and counts toward the cap (so START's maxStaff=2 = owner + 1
    // cashier).
    const activeCount = await this.prisma.staff.count({
      where: { storeId, isActive: true },
    });
    await assertWithinPlanLimit(this.prisma, storeId, 'maxStaff', activeCount);

    // Look up user by phone
    let user = await this.prisma.user.findUnique({
      where: { phone: dto.phone },
    });

    // If user not found, auto-provision with an unguessable random password.
    // Previously this used dto.phone as the password, which allowed anyone
    // who knew the phone number to log in and take the account over
    // (BE-P0-001). The person replaces it with their own, using the invite
    // code returned below.
    if (!user) {
      const randomPassword = randomBytes(32).toString('hex');
      const hashedPassword = await bcrypt.hash(randomPassword, 12);
      user = await this.prisma.user.create({
        data: {
          phone: dto.phone,
          name: dto.name,
          password: hashedPassword,
          isActive: false,
          invitePending: true,
        },
      });
    }

    // Check if staff record already exists for this user in this store
    const existing = await this.prisma.staff.findUnique({
      where: { storeId_userId: { storeId, userId: user.id } },
    });
    if (existing) {
      if (existing.isActive) {
        throw new ConflictException(
          'This user is already a staff member of this store',
        );
      }
      // Removing somebody only hides the record, which their sales and pay
      // hang on. Taken back, they get it again on the terms given now.
      const back = await this.prisma.staff.update({
        where: { id: existing.id },
        data: {
          role: dto.role,
          salary: dto.salary ?? null,
          commission: dto.commission ?? null,
          isActive: true,
        },
        include: {
          user: STAFF_USER,
        },
      });
      // Their first code went with the removal.
      return { ...back, invite: await this.invites.issue(back) };
    }

    // Create staff record
    const staff = await this.prisma.staff.create({
      data: {
        storeId,
        userId: user.id,
        role: dto.role as StaffRole,
        salary: dto.salary,
        commission: dto.commission,
      },
      include: {
        user: STAFF_USER,
      },
    });

    // The only time the code is readable: it is stored hashed.
    return { ...staff, invite: await this.invites.issue(staff) };
  }

  /** For when the first code expired, got lost or was guessed at. */
  async invite(storeId: string, id: string) {
    const invite = await this.invites.issue(await this.findOne(storeId, id));
    if (!invite) {
      throw new ConflictException(
        'This person has signed in already or was invited by another store',
      );
    }
    return invite;
  }

  /**
   * Blanks the pay of everyone but the caller, unless the caller manages
   * staff. The rest of the record is what colleagues need to see.
   */
  async hidePay<
    T extends { userId: string; salary: unknown; commission: unknown },
  >(storeId: string, callerUserId: string, staff: T[]): Promise<T[]> {
    const mayManage = await checkStaffPermission(
      this.prisma,
      storeId,
      callerUserId,
      ['staff.manage'],
    );
    if (mayManage) return staff;
    return staff.map((s) =>
      s.userId === callerUserId ? s : { ...s, salary: null, commission: null },
    );
  }

  async findAll(storeId: string, search?: string, role?: string) {
    const where: Prisma.StaffWhereInput = { storeId, isActive: true };

    if (role) {
      where.role = role as StaffRole;
    }

    if (search) {
      where.user = {
        OR: [
          { name: { contains: search, mode: 'insensitive' } },
          { phone: { contains: search, mode: 'insensitive' } },
        ],
      };
    }

    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const tomorrow = new Date(today);
    tomorrow.setDate(tomorrow.getDate() + 1);

    const staffList = await this.prisma.staff.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      include: {
        user: STAFF_USER,
        shifts: {
          where: { status: 'OPEN' },
          take: 1,
          select: { id: true, openedAt: true, status: true },
        },
        sales: {
          where: {
            createdAt: { gte: today, lt: tomorrow },
            status: { in: COUNTED_SALE_STATUSES },
          },
          select: { total: true, refundedAmount: true },
        },
      },
    });

    return staffList.map((staff) => {
      const todaySalesCount = staff.sales.length;
      const todaySalesTotal = staff.sales.reduce(
        (sum, sale) => sum + netRevenue(sale),
        0,
      );
      const isOnShift = staff.shifts.length > 0;
      const currentShift = staff.shifts[0] || null;

      const { sales, shifts, ...staffData } = staff;

      return {
        ...staffData,
        // F6.1: Staff doesn't have its own `name` column — it lives on
        // the related User. Surface a top-level `name` so a client that
        // reads `staff.name` (rather than `staff.user.name`) doesn't
        // see null. Same for `phone` for symmetry.
        name: staff.user?.name ?? null,
        phone: staff.user?.phone ?? null,
        isOnShift,
        currentShift,
        todaySalesCount,
        todaySalesTotal,
      };
    });
  }

  async findOne(storeId: string, id: string) {
    const staff = await this.prisma.staff.findFirst({
      where: { id, storeId },
      include: {
        user: STAFF_USER,
      },
    });
    if (!staff) throw new NotFoundException('Staff member not found');
    return staff;
  }

  async update(
    storeId: string,
    id: string,
    dto: UpdateStaffDto,
    callerUserId?: string,
  ) {
    const before = await this.findOne(storeId, id);

    // Guard against demoting a store's last remaining OWNER, which would
    // leave the store with no one able to perform owner-only actions.
    // (dto.role is typed as StaffRoleEnum, which excludes OWNER — any
    // accepted value here is inherently a downgrade away from OWNER.)
    if (dto.role && before.role === 'OWNER') {
      await this.assertNotLastOwner(storeId, id);
    }

    const updated = await this.prisma.staff.update({
      where: { id },
      data: {
        role: dto.role ? (dto.role as StaffRole) : undefined,
        salary: dto.salary,
        commission: dto.commission,
      },
      include: {
        user: STAFF_USER,
      },
    });

    // Deferred #2: audit any role change separately from salary tweaks
    // because role escalations carry security weight.
    if (dto.role && before.role !== dto.role) {
      void this.audit.record(
        callerUserId ?? 'system',
        'staff.role_change',
        'staff',
        id,
        { from: before.role, to: dto.role, storeId },
      );
    }

    return updated;
  }

  async remove(storeId: string, id: string, callerUserId?: string) {
    const staff = await this.findOne(storeId, id);

    if (callerUserId && staff.userId === callerUserId) {
      throw new ForbiddenException('You cannot remove your own staff record');
    }

    // Guard against removing a store's last remaining OWNER, which would
    // leave the store with no one able to perform owner-only actions.
    if (staff.role === 'OWNER') {
      await this.assertNotLastOwner(storeId, id);
    }

    const [removed] = await this.prisma.$transaction([
      this.prisma.staff.update({
        where: { id },
        data: { isActive: false },
      }),
      this.prisma.staffInvite.deleteMany({ where: { staffId: id } }),
    ]);
    return removed;
  }

  private async assertNotLastOwner(storeId: string, excludeStaffId: string) {
    const remainingOwners = await this.prisma.staff.count({
      where: {
        storeId,
        role: 'OWNER',
        isActive: true,
        id: { not: excludeStaffId },
      },
    });
    if (remainingOwners === 0) {
      throw new ForbiddenException(
        'Cannot remove or demote the last remaining owner of this store',
      );
    }
  }
}
