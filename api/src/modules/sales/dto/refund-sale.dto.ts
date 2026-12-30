import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsArray, IsOptional, IsString, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';
import { IsQuantity } from '../../../common/quantity/quantity';

export class RefundItemDto {
  @ApiProperty()
  @IsString()
  saleItemId: string;

  @ApiProperty()
  @IsQuantity()
  quantity: number;
}

export class RefundSaleDto {
  @ApiProperty({ type: [RefundItemDto] })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => RefundItemDto)
  items: RefundItemDto[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  reason?: string;
}
