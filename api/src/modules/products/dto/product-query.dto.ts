import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, IsBoolean, IsIn } from 'class-validator';
import { Type } from 'class-transformer';

export class ProductQueryDto {
  @ApiPropertyOptional({ default: 1 })
  @IsOptional()
  @Type(() => Number)
  page?: number = 1;

  @ApiPropertyOptional({ default: 20 })
  @IsOptional()
  @Type(() => Number)
  limit?: number = 20;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  search?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  categoryId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  inStock?: boolean;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  lowStock?: boolean;

  // Filtered here rather than in the app: the app only has one page.
  // `attention` is everything to restock, running low or already gone.
  @ApiPropertyOptional({ enum: ['in', 'low', 'out', 'attention'] })
  @IsOptional()
  @IsIn(['in', 'low', 'out', 'attention'])
  stock?: 'in' | 'low' | 'out' | 'attention';

  @ApiPropertyOptional({ enum: ['name', 'sellPrice', 'quantity', 'createdAt'] })
  @IsOptional()
  @IsString()
  sortBy?: string = 'createdAt';

  @ApiPropertyOptional({ enum: ['asc', 'desc'] })
  @IsOptional()
  @IsString()
  sortOrder?: 'asc' | 'desc' = 'desc';

  // F3.1: caller opts in to seeing soft-deleted (isActive=false) rows.
  // Default false → list returns only live products.
  @ApiPropertyOptional({ default: false })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  includeArchived?: boolean;

  get skip(): number {
    return ((this.page || 1) - 1) * (this.limit || 20);
  }
}
