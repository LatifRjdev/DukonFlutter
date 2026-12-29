import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsBoolean, IsIn, IsOptional, IsString } from 'class-validator';

export class ReceiptTemplateDto {
  @ApiPropertyOptional({ description: 'Store name shown on receipt' })
  @IsOptional()
  @IsString()
  storeName?: string;

  @ApiPropertyOptional({ description: 'Address line on receipt' })
  @IsOptional()
  @IsString()
  address?: string;

  @ApiPropertyOptional({ description: 'Phone number on receipt' })
  @IsOptional()
  @IsString()
  phone?: string;

  @ApiPropertyOptional({ description: 'Footer message / thank-you note' })
  @IsOptional()
  @IsString()
  footer?: string;

  @ApiPropertyOptional({ description: 'Show store logo on receipt' })
  @IsOptional()
  @IsBoolean()
  showLogo?: boolean;

  @ApiPropertyOptional({ description: 'Show barcode on receipt' })
  @IsOptional()
  @IsBoolean()
  showBarcode?: boolean;

  @ApiPropertyOptional({ description: 'Custom header text' })
  @IsOptional()
  @IsString()
  header?: string;

  @ApiPropertyOptional({ description: 'Tax ID / TIN shown on receipt' })
  @IsOptional()
  @IsString()
  taxId?: string;

  @ApiPropertyOptional({ enum: ['small', 'medium', 'large'] })
  @IsOptional()
  @IsIn(['small', 'medium', 'large'])
  fontSize?: string;

  @ApiPropertyOptional({ enum: ['58mm', '80mm'] })
  @IsOptional()
  @IsIn(['58mm', '80mm'])
  paperWidth?: string;

  @ApiPropertyOptional({ description: 'Show when the sale was made' })
  @IsOptional()
  @IsBoolean()
  showDate?: boolean;

  @ApiPropertyOptional({ description: 'Show who made the sale' })
  @IsOptional()
  @IsBoolean()
  showCashier?: boolean;

  @ApiPropertyOptional({ description: 'Show the discount line' })
  @IsOptional()
  @IsBoolean()
  showDiscount?: boolean;
}
