import { Module } from '@nestjs/common';
import { HomeController } from './home.controller.js';
import { HomeService } from './home.service.js';
import { WalletModule } from '../wallet/wallet.module.js';
import { DiscoveryModule } from '../discovery/discovery.module.js';

@Module({
  imports: [WalletModule, DiscoveryModule],
  controllers: [HomeController],
  providers: [HomeService],
  exports: [HomeService],
})
export class HomeModule {}
