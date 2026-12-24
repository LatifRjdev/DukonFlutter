import { Controller, Get, Put, Body, Param, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { StoreAccessGuard } from '../../common/guards/store-access.guard';
import { PermissionsGuard } from '../../common/guards/permissions.guard';
import { Permissions } from '../../common/decorators/permissions.decorator';
import { SubscriptionGuard } from '../../common/guards/subscription.guard';
import { RequiresFeature } from '../../common/decorators/requires-feature.decorator';
import { LoyaltyService } from './loyalty.service';
import { UpdateLoyaltySettingsDto } from './dto/update-loyalty-settings.dto';
import { LoyaltyAnalyticsQueryDto } from './dto/loyalty-analytics-query.dto';

@ApiTags('Loyalty')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, StoreAccessGuard, SubscriptionGuard, PermissionsGuard)
@RequiresFeature('hasLoyalty')
@Controller('stores/:storeId/loyalty')
export class LoyaltyController {
  constructor(private readonly loyaltyService: LoyaltyService) {}

  @Get('settings')
  @ApiOperation({ summary: 'Get loyalty program settings' })
  getSettings(@Param('storeId') storeId: string) {
    return this.loyaltyService.getSettings(storeId);
  }

  @Put('settings')
  @Permissions('store.manage')
  @ApiOperation({ summary: 'Update loyalty program settings' })
  updateSettings(
    @Param('storeId') storeId: string,
    @Body() dto: UpdateLoyaltySettingsDto,
  ) {
    return this.loyaltyService.updateSettings(storeId, dto);
  }

  @Get('customers/:customerId/balance')
  @ApiOperation({
    summary: 'Get customer loyalty balance + last 20 transactions',
  })
  getCustomerBalance(
    @Param('storeId') storeId: string,
    @Param('customerId') customerId: string,
  ) {
    return this.loyaltyService.getCustomerBalance(storeId, customerId);
  }

  @Get('analytics')
  @ApiOperation({ summary: 'Loyalty analytics: totals, participants, top customers' })
  getAnalytics(
    @Param('storeId') storeId: string,
    @Query() query: LoyaltyAnalyticsQueryDto,
  ) {
    return this.loyaltyService.getAnalytics(storeId, new Date(query.from), new Date(query.to));
  }
}
