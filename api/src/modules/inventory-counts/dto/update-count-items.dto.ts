import { ApiProperty } from '@nestjs/swagger';
import { IsArray, IsString, IsOptional, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';
import { IsQuantity } from '../../../common/quantity/quantity';

export class CountItemUpdateDto {
  @ApiProperty({ description: 'Product ID' })
  @IsString()
  productId: string;

  @ApiProperty({ description: 'Actual quantity counted', minimum: 0 })
  @IsQuantity({ allowZero: true })
  actualQty: number;
}

export class UpdateCountItemsDto {
  @ApiProperty({
    type: [CountItemUpdateDto],
    description: 'Array of product count updates',
  })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CountItemUpdateDto)
  items: CountItemUpdateDto[];
}
