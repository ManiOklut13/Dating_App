/**
 * YoUnMe Dating App — Message Requests Controller
 * PostgreSQL-backed incoming/outgoing message requests.
 * Protected by SupabaseAuthGuard.
 */

import {
  Controller,
  Get,
  Post,
  Body,
  Param,
  UseGuards,
  UsePipes,
  ValidationPipe,
} from '@nestjs/common';
import { SupabaseAuthGuard } from '../../common/guards/supabase-auth.guard.js';
import { CurrentUser } from '../../auth/decorators/current-user.decorator.js';
import { AuthenticatedUser } from '../../auth/interfaces/authenticated-user.interface.js';
import { RecordMessageRequestDto, SendMessageRequestDto, ActionChatRequestDto } from './dto/record-message-request.dto.js';
import { ChatService } from './chat.service.js';

@Controller('v1')
@UseGuards(SupabaseAuthGuard)
export class RequestsController {
  constructor(private readonly chatService: ChatService) {}

  @Post('chats/requests')
  @UsePipes(new ValidationPipe({ transform: true, whitelist: true }))
  async sendMessageRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: SendMessageRequestDto,
  ) {
    const currentUserId = user?.id || user?.uid || '';
    return this.chatService.sendMessageRequest(
      currentUserId,
      body.target_user_id,
      body.message,
      body.message_type || 'text',
    );
  }

  @Get('chats/requests/incoming')
  async getIncomingRequests(@CurrentUser() user: AuthenticatedUser) {
    const currentUserId = user?.id || user?.uid || '';
    const requests = await this.chatService.getRequests(currentUserId, 'incoming');
    return {
      success: true,
      incoming_requests: requests,
    };
  }

  @Post('chats/requests/:requestId/action')
  @UsePipes(new ValidationPipe({ transform: true, whitelist: true }))
  async actionOnRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId') requestId: string,
    @Body() body: ActionChatRequestDto,
  ) {
    const currentUserId = user?.id || user?.uid || '';
    return this.chatService.actionOnRequest(currentUserId, requestId, body.action);
  }

  @Get('chats/requests/outgoing')
  async getOutgoingRequests(@CurrentUser() user: AuthenticatedUser) {
    const currentUserId = user?.id || user?.uid || '';
    const requests = await this.chatService.getRequests(currentUserId, 'outgoing');
    return {
      success: true,
      outgoing_requests: requests,
    };
  }
}
