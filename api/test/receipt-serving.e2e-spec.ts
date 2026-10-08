import { Test } from '@nestjs/testing';
import { INestApplication, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../src/prisma/prisma.service';
import { SubscriptionsService } from '../src/modules/subscriptions/subscriptions.service';
import { AppModule } from '../src/app.module';

// Nothing serves /uploads, and both clients treat Payment.receiptImage as a
// URL regardless — the image fails on every payment that has one. This
// route fixes that; these tests are about the ownership check it must
// repeat from uploadReceipt, not just the happy path.
describe('Receipt serving (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let subs: SubscriptionsService;

  // Initialised to '' rather than undefined: Prisma drops an undefined
  // filter field, so deleteMany({ where: { id: undefined } }) empties the
  // table.
  let storeId = '';
  let userId = '';
  let subscriptionId = '';

  // A second, wholly separate store/subscription — the cross-ownership test
  // needs a payment that belongs to a DIFFERENT subscription than storeId's.
  let otherStoreId = '';
  let otherUserId = '';
  let otherSubscriptionId = '';

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleRef.createNestApplication();
    await app.init();
    prisma = app.get(PrismaService);
    subs = app.get(SubscriptionsService);

    const user = await prisma.user.create({
      data: {
        phone: `+99291${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'receipt serving e2e',
      },
    });
    userId = user.id;

    const store = await prisma.store.create({
      data: {
        name: 'receipt serving e2e store',
        ownerId: userId,
        category: 'OTHER',
      },
    });
    storeId = store.id;

    const sub = await prisma.subscription.create({
      data: {
        storeId,
        plan: 'START',
        status: 'ACTIVE',
        currentPeriodStart: new Date(),
        currentPeriodEnd: new Date(Date.now() + 30 * 86400000),
      },
    });
    subscriptionId = sub.id;

    const otherUser = await prisma.user.create({
      data: {
        phone: `+99292${Date.now().toString().slice(-7)}`,
        password: 'x',
        name: 'receipt serving e2e other user',
      },
    });
    otherUserId = otherUser.id;

    const otherStore = await prisma.store.create({
      data: {
        name: 'receipt serving e2e other store',
        ownerId: otherUserId,
        category: 'OTHER',
      },
    });
    otherStoreId = otherStore.id;

    // Its own subscription, not a shared one — a shared subscription would
    // make the cross-ownership test pass against a widened query too (see
    // Step 6 of the plan).
    const otherSub = await prisma.subscription.create({
      data: {
        storeId: otherStoreId,
        plan: 'START',
        status: 'ACTIVE',
        currentPeriodStart: new Date(),
        currentPeriodEnd: new Date(Date.now() + 30 * 86400000),
      },
    });
    otherSubscriptionId = otherSub.id;
  });

  afterEach(async () => {
    await prisma.payment.deleteMany({ where: { subscriptionId } });
    await prisma.payment.deleteMany({
      where: { subscriptionId: otherSubscriptionId },
    });
  });

  afterAll(async () => {
    await prisma.payment.deleteMany({ where: { subscriptionId } });
    await prisma.payment.deleteMany({
      where: { subscriptionId: otherSubscriptionId },
    });
    await prisma.subscription.deleteMany({ where: { storeId } });
    await prisma.subscription.deleteMany({ where: { storeId: otherStoreId } });
    await prisma.notification.deleteMany({ where: { storeId } });
    await prisma.notification.deleteMany({ where: { storeId: otherStoreId } });
    await prisma.store.deleteMany({ where: { id: storeId } });
    await prisma.store.deleteMany({ where: { id: otherStoreId } });
    await prisma.user.deleteMany({ where: { id: userId } });
    await prisma.user.deleteMany({ where: { id: otherUserId } });
    await app.close();
  });

  it('should refuse a payment belonging to another store', async () => {
    // THE test. A happy-path check alone would pass against a route with no
    // ownership check at all, which is exactly the shape of bug that makes
    // one merchant's payment document readable by another.
    const foreign = await prisma.payment.create({
      data: {
        subscriptionId: otherSubscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CARD',
        status: 'PENDING',
        receiptImage: 'uploads/receipts/does-not-matter.jpg',
      },
    });

    await expect(
      subs.getReceiptPath(storeId, foreign.id),
    ).rejects.toThrow(NotFoundException);
  });

  it('should refuse a payment that has no receipt', async () => {
    const bare = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CASH',
        status: 'PENDING',
      },
    });
    await expect(subs.getReceiptPath(storeId, bare.id)).rejects.toThrow(
      NotFoundException,
    );
  });

  it('should return the stored path for the owning store', async () => {
    const mine = await prisma.payment.create({
      data: {
        subscriptionId,
        amount: 400,
        currency: 'TJS',
        method: 'CARD',
        status: 'PENDING',
        receiptImage: 'uploads/receipts/mine.jpg',
      },
    });
    await expect(subs.getReceiptPath(storeId, mine.id)).resolves.toBe(
      'uploads/receipts/mine.jpg',
    );
  });
});
