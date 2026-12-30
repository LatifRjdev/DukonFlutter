import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsNumber, IsOptional, Min } from 'class-validator';

export class CloseShiftDto {
  @ApiProperty({ description: 'Actual closing cash amount in the drawer' })
  @IsNumber()
  @Min(0)
  closingCash: number;

  @ApiPropertyOptional({
    description: 'Cash taken out of the drawer during the shift',
  })
  @IsOptional()
  @IsNumber()
  @Min(0)
  cashWithdrawals?: number;
}
