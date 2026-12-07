/**
 * YoUnMe Dating App — Record Message Request DTO
 * Aligned with 22-table schema v3.2 (swipes_interactions → is_message_request / message_request_id).
 */

import { IsIn, IsNotEmpty, IsOptional, IsUUID, IsString } from 'class-validator';
import { Type } from 'class-transformer';

export class RecordMessageRequestDto {
  @IsUUID()
  @IsNotEmpty({ message: 'request_id cannot be empty' })
  request_id!: string;

  @IsIn(['crush', 'like', 'dislike'])
  @IsNotEmpty({ message: 'action cannot be empty' })
  action!: 'crush' | 'like' | 'dislike';

  @IsString()
  @IsOptional()
  notes?: string;
}

export class SendMessageRequestDto {
  @IsUUID()
  @IsNotEmpty({ message: 'target_user_id cannot be empty' })
  target_user_id!: string;

  @IsString()
  @IsNotEmpty({ message: 'message cannot be empty' })
  message!: string;

  @IsIn(['text', 'audio', 'voice_note', 'icebreaker'])
  @IsOptional()
  message_type?: 'text' | 'audio' | 'voice_note' | 'icebreaker';
}

export class ActionChatRequestDto {
  @IsUUID()
  @IsOptional()
  request_id?: string;

  @IsIn(['accept', 'decline', 'crush', 'like', 'dislike'])
  @IsNotEmpty({ message: 'action cannot be empty' })
  action!: 'accept' | 'decline' | 'crush' | 'like' | 'dislike';

  @IsString()
  @IsOptional()
  notes?: string;
}