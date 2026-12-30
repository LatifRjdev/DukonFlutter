import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsString,
  IsOptional,
  IsEnum,
  IsNumber,
  Matches,
} from 'class-validator';

export enum StaffRoleEnum {
  ADMIN = 'ADMIN',
  CASHIER = 'CASHIER',
  WAREHOUSE = 'WAREHOUSE',
}

export class CreateStaffDto {
  @ApiProperty()
  @IsString()
  name: string;

  // The person signs in with this number, so it has to look the same here.
  @ApiProperty({ example: '+992901234567' })
  @Matches(/^\+992\d{9}$/, {
    message: 'Неверный формат номера телефона',
  })
  phone: string;

  @ApiProperty({ enum: StaffRoleEnum })
  @IsEnum(StaffRoleEnum)
  role: StaffRoleEnum;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  salary?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsNumber()
  commission?: number;
}
