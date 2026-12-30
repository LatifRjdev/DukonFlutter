import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsString,
  IsOptional,
  IsNumber,
  IsEnum,
  IsArray,
  ValidateNested,
  Min,
  IsDateString,
  IsBoolean,
  IsInt,
} from 'class-validator';
import { IsQuantity } from '../../../common/quantity/quantity';

export enum SalePaymentType {
  CASH = 'CASH',
  CARD = 'CARD',
  DEBT = 'DEBT',
  MIXED = 'MIXED',
  LOYALTY_POINTS = 'LOYALTY_POINTS',
}

export enum DiscountType {
  PERCENTAGE = 'PERCENTAGE',
  FIXED = 'FIXED',
}

export class SaleItemDto {
  @ApiProperty()
  @IsString()
  productId: string;

  @ApiProperty()
  @IsQuantity()
  quantity: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  discount?: number;
}

export class CreateSaleDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  customerId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  staffId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  shiftId?: string;

  @ApiProperty({ type: [SaleItemDto] })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => SaleItemDto)
  items: SaleItemDto[];

  @ApiPropertyOptional({ default: 0 })
  @IsOptional()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  discount?: number;

  @ApiPropertyOptional({ enum: DiscountType })
  @IsOptional()
  @IsEnum(DiscountType)
  discountType?: DiscountType;

  @ApiProperty({ enum: SalePaymentType })
  @IsEnum(SalePaymentType)
  paymentType: SalePaymentType;

  @ApiProperty()
  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  paidAmount: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  dueDate?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  notes?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  localId?: string;

  // Client-supplied real-world sale time. For online sales the client may
  // omit it and the server stamps `now()`. For offline sales replayed by
  // the sync engine, the original cash-register time MUST be passed in
  // here so end-of-day reports group the sale under the correct day even
  // if reconnect spans midnight.
  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  occurredAt?: string;

  @ApiPropertyOptional({
    description: 'Loyalty points to redeem (reduces total)',
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  redemptionPoints?: number;

  // Asked for rather than applied unprompted: a till that does not know about
  // the discount has shown the customer, and taken, the full price.
  @ApiPropertyOptional({
    description:
      "Apply the store's birthday discount. Refused when the sale is not on the customer's birthday",
  })
  @IsOptional()
  @IsBoolean()
  birthdayDiscount?: boolean;
}
