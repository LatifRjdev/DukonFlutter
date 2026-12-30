import {
  BadRequestException,
  Controller,
  Get,
  NotFoundException,
  Param,
  Post,
  Res,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import {
  ApiBearerAuth,
  ApiBody,
  ApiConsumes,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import { existsSync } from 'node:fs';
import { basename, dirname } from 'node:path';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Permissions } from '../../common/decorators/permissions.decorator';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { PermissionsGuard } from '../../common/guards/permissions.guard';
import { StoreAccessGuard } from '../../common/guards/store-access.guard';
import { PrismaService } from '../../prisma/prisma.service';
import { PhotosService, removePhotos } from './photos.service';

const PHOTO = () =>
  FileInterceptor('file', { limits: { fileSize: 5 * 1024 * 1024 } });
const BODY = {
  schema: {
    type: 'object',
    properties: { file: { type: 'string', format: 'binary' } },
  },
};

@ApiTags('Photos')
@Controller()
export class PhotosController {
  constructor(
    private photos: PhotosService,
    private prisma: PrismaService,
  ) {}

  @Post('stores/:storeId/products/:id/photo')
  @UseGuards(JwtAuthGuard, StoreAccessGuard, PermissionsGuard)
  @Permissions('products.manage')
  @UseInterceptors(PHOTO())
  @ApiBearerAuth()
  @ApiConsumes('multipart/form-data')
  @ApiBody(BODY)
  @ApiOperation({ summary: 'Set the photo of a product' })
  async setProductPhoto(
    @Param('storeId') storeId: string,
    @Param('id') id: string,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    const product = await this.prisma.product.findFirst({
      where: { id, storeId, isActive: true },
      select: { imageUrl: true },
    });
    if (!product) throw new NotFoundException('Product not found');

    const imageUrl = await this.save(file);
    await this.prisma.product.update({ where: { id }, data: { imageUrl } });
    await removePhotos(product.imageUrl);
    return { imageUrl };
  }

  @Post('users/me/photo')
  @UseGuards(JwtAuthGuard)
  @UseInterceptors(PHOTO())
  @ApiBearerAuth()
  @ApiConsumes('multipart/form-data')
  @ApiBody(BODY)
  @ApiOperation({ summary: 'Set the photo of the current user' })
  async setMyPhoto(
    @CurrentUser('id') userId: string,
    @UploadedFile() file?: Express.Multer.File,
  ) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { avatar: true },
    });
    const avatar = await this.save(file);
    await this.prisma.user.update({ where: { id: userId }, data: { avatar } });
    await removePhotos(user.avatar);
    return { avatar };
  }

  @Get('photos/:name')
  @ApiOperation({ summary: 'Show a photo' })
  show(@Param('name') name: string, @Res() res: Response) {
    const path = this.photos.pathOf(name);
    if (!path || !existsSync(path)) throw new NotFoundException();
    // A new photo gets a new address, so this one never changes.
    res.sendFile(basename(path), {
      // Without a root, a dot anywhere above the folder hides every file.
      root: dirname(path),
      maxAge: '365d',
      immutable: true,
    });
  }

  private save(file?: Express.Multer.File): Promise<string> {
    if (!file) throw new BadRequestException('Файл не загружен');
    return this.photos.save(file.buffer);
  }
}
