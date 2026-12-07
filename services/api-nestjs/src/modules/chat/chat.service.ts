/**
 * YoUnMe Dating App — Chat Service
 * PostgreSQL-backed matches, conversations, messages, icebreakers,
 * message requests, and Contact Guard enforcement.
 */

import {
  Injectable,
  NotFoundException,
  HttpException,
  HttpStatus,
  Optional,
  Logger,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { DatabaseService } from '../database/database.service.js';
import { db } from '../../database/db.js';
import { ContactGuardService } from './contact-guard.service.js';
import type { SendMessageDto } from './dto/send-message.dto.js';

@Injectable()
export class ChatService {
  private readonly logger = new Logger(ChatService.name);

  constructor(
    private readonly contactGuard: ContactGuardService,
    @Optional() private readonly databaseService?: DatabaseService,
  ) {}

  private isUuid(val?: string | null): boolean {
    if (!val) return false;
    return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(val);
  }

  async getMatches(userId?: string) {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }

    if (this.databaseService?.isConnected) {
      const res = await this.databaseService.query(
        `SELECT
           m.id AS match_id,
           m.matched_at,
           m.status,
           r.id AS room_id,
           CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END AS counterpart_user_id,
           p.nickname AS counterpart_nickname,
           p.first_name AS counterpart_first_name,
           p.city AS counterpart_city,
           p.profession AS counterpart_profession,
           p.is_verified AS counterpart_is_verified,
           p.avatar_object_key,
           (SELECT ph.photo_uri FROM user_photos ph
            WHERE ph.user_id = (CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END)
            ORDER BY ph.is_primary DESC, ph.display_order ASC LIMIT 1) AS primary_photo,
           lm.id AS last_msg_id,
           lm.raw_content AS last_msg_content,
           lm.sender_id AS last_msg_sender_id,
           lm.status AS last_msg_status,
           lm.created_at AS last_msg_created_at
         FROM matches m
         LEFT JOIN chat_rooms r ON r.match_id = m.id
         LEFT JOIN user_profiles p
           ON p.user_id = (CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END)
         LEFT JOIN LATERAL (
           SELECT id, raw_content, sender_id, status, created_at
           FROM chat_messages cm
           WHERE cm.room_id = r.id
           ORDER BY cm.created_at DESC
           LIMIT 1
         ) lm ON true
         WHERE (m.user_a_id = $1 OR m.user_b_id = $1)
           AND m.status = 'active'
         ORDER BY COALESCE(lm.created_at, m.matched_at) DESC`,
        [userId],
      );

      const matches = res.rows.map((row) => ({
        id: row.match_id,
        room_id: row.room_id || row.match_id,
        matched_at: row.matched_at,
        status: row.status,
        counterpart: {
          user_id: row.counterpart_user_id,
          nickname: row.counterpart_first_name || row.counterpart_nickname || 'Member',
          avatar: row.primary_photo || row.avatar_object_key || null,
          city: row.counterpart_city || '',
          profession: row.counterpart_profession || '',
          is_verified: Boolean(row.counterpart_is_verified),
        },
        last_message: row.last_msg_id
          ? {
              id: row.last_msg_id,
              raw_content: row.last_msg_content,
              sender_id: row.last_msg_sender_id,
              status: row.last_msg_status,
              created_at: row.last_msg_created_at,
            }
          : null,
        unread_count: 0,
      }));

      return { success: true, matches };
    }

    // Unit-test / non-DB fallback
    const userMatches: any[] = [];
    for (const m of db.matches.values()) {
      if (m.user_a_id === userId || m.user_b_id === userId) {
        const counterpartId = m.user_a_id === userId ? m.user_b_id : m.user_a_id;
        const counterpartProfile = db.profiles.get(counterpartId);
        const chatRoom = Array.from(db.chatRooms.values()).find((r) => r.match_id === m.id);
        const roomMessages = chatRoom
          ? db.messages.filter((msg) => msg.room_id === chatRoom.id)
          : [];
        const lastMsg = roomMessages[roomMessages.length - 1] || null;
        userMatches.push({
          id: m.id,
          room_id: chatRoom?.id || m.id,
          matched_at: m.matched_at,
          status: m.status,
          counterpart: {
            user_id: counterpartId,
            nickname: counterpartProfile?.first_name || counterpartProfile?.nickname || 'Member',
            avatar: counterpartProfile?.avatar_object_key || null,
            city: counterpartProfile?.city || '',
            is_verified: counterpartProfile?.is_verified || false,
          },
          last_message: lastMsg
            ? {
                id: lastMsg.id,
                raw_content: lastMsg.raw_content,
                sender_id: lastMsg.sender_id,
                status: lastMsg.status,
                created_at: lastMsg.created_at,
              }
            : null,
          unread_count: 0,
        });
      }
    }
    return { success: true, matches: userMatches };
  }

  async getLikesYou(userId?: string) {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }

    if (this.databaseService?.isConnected) {
      const res = await this.databaseService.query(
        `SELECT
           s.actor_user_id,
           s.action_type,
           s.created_at,
           p.nickname,
           p.first_name,
           p.city,
           p.date_of_birth,
           p.is_verified,
           p.avatar_object_key,
           (SELECT ph.photo_uri FROM user_photos ph
            WHERE ph.user_id = s.actor_user_id
            ORDER BY ph.is_primary DESC, ph.display_order ASC LIMIT 1) AS primary_photo
         FROM swipes_interactions s
         JOIN user_profiles p ON p.user_id = s.actor_user_id
         WHERE s.target_user_id = $1
           AND s.action_type IN ('like', 'spark')
           AND (s.is_reverted IS FALSE OR s.is_reverted IS NULL)
           AND NOT EXISTS (
             SELECT 1 FROM matches m
             WHERE ((m.user_a_id = $1 AND m.user_b_id = s.actor_user_id)
                 OR (m.user_a_id = s.actor_user_id AND m.user_b_id = $1))
               AND m.status = 'active'
           )
         ORDER BY s.created_at DESC`,
        [userId],
      );

      const items = res.rows.map((r) => {
        const displayName = r.first_name || r.nickname || 'Member';
        let age = 24;
        if (r.date_of_birth) {
          const dob = new Date(r.date_of_birth);
          if (!isNaN(dob.getTime())) {
            age = Math.max(18, Math.floor((Date.now() - dob.getTime()) / (365.25 * 86400000)));
          }
        }
        return {
          actor_user_id: r.actor_user_id,
          nickname: displayName,
          age,
          blurred_avatar: r.primary_photo || r.avatar_object_key || null,
          city: r.city || '',
          is_verified: Boolean(r.is_verified),
          action_type: r.action_type,
          created_at: r.created_at,
        };
      });

      return {
        success: true,
        count: items.length,
        likes_stack: items,
        unlock_fee_coins: 50,
      };
    }

    const incomingLikes = db.swipes.filter(
      (s) =>
        s.target_user_id === userId &&
        (s.action_type === 'like' || s.action_type === 'spark') &&
        !s.is_reverted,
    );
    const items = incomingLikes.map((s) => {
      const prof = db.profiles.get(s.actor_user_id);
      return {
        actor_user_id: s.actor_user_id,
        nickname: prof?.first_name || prof?.nickname || 'Member',
        age: 24,
        blurred_avatar: prof?.avatar_object_key || null,
        city: prof?.city || '',
        action_type: s.action_type,
        created_at: s.created_at,
      };
    });
    return { success: true, count: items.length, likes_stack: items, unlock_fee_coins: 50 };
  }

  private async resolvePostgresRoom(conversationId: string): Promise<{
    id: string;
    match_id: string | null;
    request_sender_id: string | null;
    request_receiver_id: string | null;
    request_status: string | null;
    contact_share_unlocked: boolean;
    matched_at: string | null;
  } | null> {
    if (!this.databaseService?.isConnected || !this.isUuid(conversationId)) {
      return null;
    }

    const res = await this.databaseService.query(
      `SELECT r.id, r.match_id, r.request_sender_id, r.request_receiver_id,
              r.request_status, r.contact_share_unlocked, m.matched_at
       FROM chat_rooms r
       LEFT JOIN matches m ON m.id = r.match_id
       WHERE r.id = $1 OR r.match_id = $1
       LIMIT 1`,
      [conversationId],
    );
    if (res.rows.length > 0) {
      return res.rows[0];
    }

    // If conversationId is an existing match UUID without a chat_rooms row yet, create the room
    const matchRes = await this.databaseService.query(
      `SELECT id, user_a_id, user_b_id, matched_at FROM matches WHERE id = $1 LIMIT 1`,
      [conversationId],
    );
    if (matchRes.rows.length > 0) {
      const m = matchRes.rows[0];
      const inserted = await this.databaseService.query(
        `INSERT INTO chat_rooms (id, match_id, request_sender_id, request_receiver_id, request_status, created_at)
         VALUES (gen_random_uuid(), $1, $2, $3, 'accepted', now())
         ON CONFLICT (match_id) DO UPDATE SET request_status = 'accepted'
         RETURNING id, match_id, request_sender_id, request_receiver_id, request_status, contact_share_unlocked`,
        [m.id, m.user_a_id, m.user_b_id],
      );
      return { ...inserted.rows[0], matched_at: m.matched_at };
    }

    return null;
  }

  async sendMessageRequest(
    senderId: string,
    targetUserId: string,
    rawContent: string,
    messageType: string = 'text',
  ) {
    const trimmed = (rawContent || '').trim();
    if (!senderId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }
    if (!targetUserId || !this.isUuid(targetUserId)) {
      throw new HttpException('Valid target_user_id is required', HttpStatus.BAD_REQUEST);
    }
    if (!trimmed) {
      throw new HttpException('Message cannot be empty', HttpStatus.BAD_REQUEST);
    }
    if (senderId === targetUserId) {
      throw new HttpException('Cannot send a message request to yourself', HttpStatus.BAD_REQUEST);
    }

    if (this.databaseService?.isConnected) {
      const targetCheck = await this.databaseService.query(
        `SELECT id FROM app_users WHERE id = $1 LIMIT 1`,
        [targetUserId],
      );
      if (targetCheck.rows.length === 0) {
        throw new NotFoundException('Recipient profile not found');
      }

      // Check existing match first
      const matchRes = await this.databaseService.query(
        `SELECT id, status FROM matches
         WHERE ((user_a_id = $1 AND user_b_id = $2) OR (user_a_id = $2 AND user_b_id = $1))
           AND status = 'active'
         LIMIT 1`,
        [senderId, targetUserId],
      );

      let room: any = null;
      if (matchRes.rows.length > 0) {
        const matchId = matchRes.rows[0].id;
        room = await this.resolvePostgresRoom(matchId);
      }

      if (!room) {
        const existingRoom = await this.databaseService.query(
          `SELECT id, match_id, request_sender_id, request_receiver_id, request_status, contact_share_unlocked
           FROM chat_rooms
           WHERE (request_sender_id = $1 AND request_receiver_id = $2)
              OR (request_sender_id = $2 AND request_receiver_id = $1)
           ORDER BY created_at DESC
           LIMIT 1`,
          [senderId, targetUserId],
        );

        if (existingRoom.rows.length > 0) {
          room = existingRoom.rows[0];
          if (room.request_status === 'declined') {
            await this.databaseService.query(
              `UPDATE chat_rooms
               SET request_sender_id = $2,
                   request_receiver_id = $3,
                   request_status = 'pending',
                   last_message_at = now()
               WHERE id = $1`,
              [room.id, senderId, targetUserId],
            );
            room.request_status = 'pending';
          }
        } else {
          const insertedRoom = await this.databaseService.query(
            `INSERT INTO chat_rooms (
               id, match_id, request_sender_id, request_receiver_id,
               request_status, contact_share_unlocked, last_message_at, created_at
             )
             VALUES (gen_random_uuid(), NULL, $1, $2, 'pending', false, now(), now())
             RETURNING id, match_id, request_sender_id, request_receiver_id, request_status, contact_share_unlocked`,
            [senderId, targetUserId],
          );
          room = insertedRoom.rows[0];
        }
      }

      const guard = this.contactGuard.check(trimmed, 0, 0);
      if (guard.blocked) {
        throw new HttpException(
          {
            error: 'CONTACT_GUARD_VIOLATION',
            reason: guard.reason,
            detected_type: guard.detected,
            strike_count: 0,
            unlock_rule: 'Unlocks after 3 days of matching or 20 message pairs exchanged.',
          },
          HttpStatus.UNPROCESSABLE_ENTITY,
        );
      }

      const allowedTypes = new Set(['text', 'audio', 'photo', 'icebreaker']);
      const normalizedType =
        messageType === 'voice_note' ? 'audio' : allowedTypes.has(messageType) ? messageType : 'text';

      const msgRes = await this.databaseService.query(
        `INSERT INTO chat_messages (
           id, room_id, sender_id, message_type, raw_content, is_view_once,
           scan_status, is_flagged, is_message_pinned, status, sent_at, created_at
         )
         VALUES (gen_random_uuid(), $1, $2, $3, $4, false, 'clean', false, false, 'sent', now(), now())
         RETURNING *`,
        [room.id, senderId, normalizedType, trimmed],
      );

      await this.databaseService.query(
        `UPDATE chat_rooms SET last_message_at = now() WHERE id = $1`,
        [room.id],
      );

      return {
        success: true,
        request_id: room.id,
        room_id: room.id,
        request_status: room.request_status || 'pending',
        message: msgRes.rows[0],
      };
    }

    throw new HttpException(
      'Database is currently unavailable. Message request could not be stored.',
      HttpStatus.SERVICE_UNAVAILABLE,
    );
  }

  async getMessages(roomId: string) {
    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(roomId);
      if (!room) {
        throw new NotFoundException('Chat room not found');
      }

      const msgsRes = await this.databaseService.query(
        `SELECT id, room_id, sender_id, message_type, raw_content, is_view_once,
                scan_status, is_flagged, is_message_pinned, status, sent_at,
                delivered_at, read_at, created_at
         FROM chat_messages
         WHERE room_id = $1
         ORDER BY created_at ASC`,
        [room.id],
      );

      const matchedDate = room.matched_at ? new Date(room.matched_at).getTime() : Date.now();
      const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));

      return {
        success: true,
        room_id: room.id,
        match_id: room.match_id,
        active_days: activeDays,
        messages: msgsRes.rows,
      };
    }

    const chatRoom = this.resolveChatRoom(roomId);
    if (!chatRoom) {
      throw new NotFoundException('Chat room not found');
    }
    const match = chatRoom.match_id ? db.matches.get(chatRoom.match_id) : null;
    const msgs = db.messages.filter((m) => m.room_id === chatRoom.id);
    const matchedDate = match ? new Date(match.matched_at).getTime() : Date.now();
    const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));
    return {
      success: true,
      room_id: chatRoom.id,
      match_id: chatRoom.match_id,
      active_days: activeDays,
      messages: msgs,
    };
  }

  async sendMessage(body: SendMessageDto) {
    const { room_id, message_type, raw_content, vanish_seconds, sender_id } = body || {};
    if (!sender_id) {
      throw new HttpException('Authenticated sender_id is required', HttpStatus.UNAUTHORIZED);
    }
    if (!room_id) {
      throw new HttpException('room_id is required', HttpStatus.BAD_REQUEST);
    }

    if (this.databaseService?.isConnected) {
      return this.sendConversationMessage(room_id, body);
    }

    const chatRoom = this.resolveChatRoom(room_id);
    if (!chatRoom) {
      throw new NotFoundException('Chat room not found');
    }

    const match = chatRoom.match_id ? db.matches.get(chatRoom.match_id) : null;
    const matchedDate = match ? new Date(match.matched_at).getTime() : Date.now();
    const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));
    const messagePairCount = db.messages.filter((m) => m.room_id === chatRoom.id).length;

    const guard = this.contactGuard.check(raw_content || '', activeDays, messagePairCount);
    if (guard.blocked) {
      const currentStrikes = this.contactGuard.registerStrike(sender_id);
      throw new HttpException(
        {
          error: 'CONTACT_GUARD_VIOLATION',
          reason: guard.reason,
          detected_type: guard.detected,
          strike_count: currentStrikes,
          unlock_rule: 'Unlocks after 3 days of matching or 20 message pairs exchanged.',
        },
        HttpStatus.UNPROCESSABLE_ENTITY,
      );
    }

    const newMsg = {
      id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
      room_id: chatRoom.id,
      sender_id,
      message_type: (message_type || 'text') as any,
      raw_content: raw_content || '',
      is_view_once: !!vanish_seconds,
      scan_status: 'clean' as const,
      is_flagged: false,
      is_message_pinned: false,
      status: 'sent' as const,
      sent_at: new Date().toISOString(),
      created_at: new Date().toISOString(),
    };
    db.messages.push(newMsg);
    chatRoom.last_message_at = newMsg.created_at;

    return { success: true, message: newMsg };
  }

  async getConversations(userId?: string) {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }

    if (this.databaseService?.isConnected) {
      const res = await this.databaseService.query(
        `SELECT
           r.id AS room_id,
           r.match_id,
           r.request_sender_id,
           r.request_receiver_id,
           r.request_status,
           r.contact_share_unlocked,
           r.last_message_at,
           r.created_at AS room_created_at,
           m.matched_at,
           m.status AS match_status,
           COALESCE(
             CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END,
             CASE WHEN r.request_sender_id = $1 THEN r.request_receiver_id ELSE r.request_sender_id END
           ) AS counterpart_user_id,
           p.nickname AS counterpart_nickname,
           p.first_name AS counterpart_first_name,
           p.city AS counterpart_city,
           p.profession AS counterpart_profession,
           p.is_verified AS counterpart_is_verified,
           p.avatar_object_key AS counterpart_avatar_key,
           (SELECT ph.photo_uri FROM user_photos ph
            WHERE ph.user_id = COALESCE(
              CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END,
              CASE WHEN r.request_sender_id = $1 THEN r.request_receiver_id ELSE r.request_sender_id END
            )
            ORDER BY ph.is_primary DESC, ph.display_order ASC LIMIT 1) AS primary_photo,
           lm.id AS last_msg_id,
           lm.raw_content AS last_msg_content,
           lm.sender_id AS last_msg_sender_id,
           lm.status AS last_msg_status,
           lm.created_at AS last_msg_created_at
         FROM chat_rooms r
         LEFT JOIN matches m ON m.id = r.match_id
         LEFT JOIN user_profiles p ON p.user_id = COALESCE(
           CASE WHEN m.user_a_id = $1 THEN m.user_b_id ELSE m.user_a_id END,
           CASE WHEN r.request_sender_id = $1 THEN r.request_receiver_id ELSE r.request_sender_id END
         )
         LEFT JOIN LATERAL (
           SELECT id, raw_content, sender_id, status, created_at
           FROM chat_messages cm
           WHERE cm.room_id = r.id
           ORDER BY cm.created_at DESC
           LIMIT 1
         ) lm ON true
         WHERE (
           (m.id IS NOT NULL AND m.status = 'active' AND (m.user_a_id = $1 OR m.user_b_id = $1))
           OR (m.id IS NULL AND (r.request_sender_id = $1 OR r.request_receiver_id = $1))
         )
         ORDER BY COALESCE(lm.created_at, r.last_message_at, r.created_at) DESC`,
        [userId],
      );

      const conversations = res.rows.map((row) => {
        const matchedDate = row.matched_at
          ? new Date(row.matched_at).getTime()
          : new Date(row.room_created_at).getTime();
        const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));
        const isIncoming = !row.match_id && row.request_receiver_id === userId;

        return {
          id: row.room_id,
          room_id: row.room_id,
          match_id: row.match_id || null,
          counterpart_user_id: row.counterpart_user_id,
          counterpart_nickname: row.counterpart_first_name || row.counterpart_nickname || 'Member',
          counterpart_avatar: row.primary_photo || row.counterpart_avatar_key || null,
          counterpart_city: row.counterpart_city || '',
          counterpart_profession: row.counterpart_profession || '',
          counterpart_is_verified: Boolean(row.counterpart_is_verified),
          status: row.match_status || row.request_status || 'active',
          matched_at: row.matched_at || row.room_created_at,
          last_message: row.last_msg_id
            ? {
                id: row.last_msg_id,
                raw_content: row.last_msg_content,
                sender_id: row.last_msg_sender_id,
                status: row.last_msg_status,
                created_at: row.last_msg_created_at,
              }
            : null,
          active_days: activeDays,
          contact_share_unlocked: Boolean(row.contact_share_unlocked),
          is_incoming_request: isIncoming,
        };
      });

      return { success: true, conversations };
    }

    // Unit-test / non-DB fallback
    const userMatches: any[] = [];
    for (const m of db.matches.values()) {
      if (m.user_a_id === userId || m.user_b_id === userId) {
        const counterpartId = m.user_a_id === userId ? m.user_b_id : m.user_a_id;
        const counterpartProfile = db.profiles.get(counterpartId);
        const chatRoom = Array.from(db.chatRooms.values()).find((r) => r.match_id === m.id);
        const roomMessages = chatRoom
          ? db.messages.filter((msg) => msg.room_id === chatRoom.id)
          : [];
        const lastMsg = roomMessages[roomMessages.length - 1] || null;
        const matchedDate = m.matched_at ? new Date(m.matched_at).getTime() : Date.now();
        const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));

        userMatches.push({
          id: chatRoom?.id || m.id,
          room_id: chatRoom?.id || m.id,
          match_id: m.id,
          counterpart_user_id: counterpartId,
          counterpart_nickname: counterpartProfile?.first_name || counterpartProfile?.nickname || 'Member',
          counterpart_avatar: counterpartProfile?.avatar_object_key || null,
          counterpart_city: counterpartProfile?.city || '',
          counterpart_is_verified: counterpartProfile?.is_verified || false,
          status: m.status,
          matched_at: m.matched_at,
          last_message: lastMsg
            ? {
                id: lastMsg.id,
                raw_content: lastMsg.raw_content,
                sender_id: lastMsg.sender_id,
                status: lastMsg.status,
                created_at: lastMsg.created_at,
              }
            : null,
          active_days: activeDays,
          contact_share_unlocked: chatRoom?.contact_share_unlocked || false,
        });
      }
    }
    return { success: true, conversations: userMatches };
  }

  private resolveChatRoom(conversationId: string) {
    return (
      db.chatRooms.get(conversationId) ||
      Array.from(db.chatRooms.values()).find((r) => r.match_id === conversationId)
    );
  }

  async getConversationMessages(
    userId: string,
    conversationId: string,
    page?: number,
    limit?: number,
  ) {
    const pageNum = page || 1;
    const pageSize = limit || 50;
    const offset = (pageNum - 1) * pageSize;

    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(conversationId);
      if (!room) {
        throw new NotFoundException('Conversation not found');
      }

      const countRes = await this.databaseService.query(
        `SELECT COUNT(*)::int AS total FROM chat_messages WHERE room_id = $1`,
        [room.id],
      );
      const msgsRes = await this.databaseService.query(
        `SELECT id, room_id, sender_id, message_type, raw_content, is_view_once,
                scan_status, is_flagged, is_message_pinned, status, sent_at,
                delivered_at, read_at, created_at
         FROM chat_messages
         WHERE room_id = $1
         ORDER BY created_at DESC
         LIMIT $2 OFFSET $3`,
        [room.id, pageSize, offset],
      );

      // Mark partner messages read when user views them
      if (this.isUuid(userId)) {
        await this.databaseService.query(
          `UPDATE chat_messages
           SET status = 'read', read_at = COALESCE(read_at, now())
           WHERE room_id = $1 AND sender_id != $2 AND status != 'read'`,
          [room.id, userId],
        );
      }

      return {
        success: true,
        room_id: room.id,
        messages: msgsRes.rows,
        page: pageNum,
        page_size: pageSize,
        total_count: countRes.rows[0]?.total || 0,
      };
    }

    const chatRoom = this.resolveChatRoom(conversationId);
    if (!chatRoom) {
      throw new NotFoundException('Conversation not found');
    }
    const msgs = db.messages.filter((m) => m.room_id === chatRoom.id);
    const sortedMsgs = msgs.sort((a, b) => new Date(b.created_at).getTime() - new Date(a.created_at).getTime());
    const paginatedMsgs = sortedMsgs.slice(offset, offset + pageSize);
    return {
      success: true,
      room_id: chatRoom.id,
      messages: paginatedMsgs,
      page: pageNum,
      page_size: pageSize,
      total_count: sortedMsgs.length,
    };
  }

  async sendConversationMessage(
    conversationId: string,
    body: SendMessageDto,
  ) {
    const { message_type, raw_content, vanish_seconds, sender_id } = body || {};
    if (!sender_id) {
      throw new HttpException('Authenticated sender_id is required', HttpStatus.UNAUTHORIZED);
    }

    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(conversationId);
      if (!room) {
        throw new NotFoundException('Chat room not found');
      }

      const matchedDate = room.matched_at ? new Date(room.matched_at).getTime() : Date.now();
      const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));
      const countRes = await this.databaseService.query(
        `SELECT COUNT(*)::int AS cnt FROM chat_messages WHERE room_id = $1`,
        [room.id],
      );
      const messagePairCount = Number(countRes.rows[0]?.cnt || 0);

      if (!room.contact_share_unlocked) {
        const guard = this.contactGuard.check(raw_content || '', activeDays, messagePairCount);
        if (guard.blocked) {
          const strikes = this.contactGuard.registerStrike(sender_id);
          throw new HttpException(
            {
              error: 'CONTACT_GUARD_VIOLATION',
              reason: guard.reason,
              detected_type: guard.detected,
              strike_count: strikes,
              unlock_rule: 'Unlocks after 3 days of matching or 20 message pairs exchanged.',
            },
            HttpStatus.UNPROCESSABLE_ENTITY,
          );
        }
      }

      const msgId = crypto.randomUUID();
      const allowedTypes = new Set([
        'text', 'gif', 'voice', 'image', 'sticker', 'gift', 'date_invite', 'call_log', 'memory_card',
      ]);
      const finalType = allowedTypes.has(message_type || '') ? message_type : 'text';

      const insertRes = await this.databaseService.query(
        `INSERT INTO chat_messages (
           id, room_id, sender_id, message_type, raw_content,
           is_view_once, scan_status, is_flagged, is_message_pinned,
           status, sent_at, created_at
         ) VALUES (
           $1, $2, $3, $4, $5,
           $6, 'clean', false, false,
           'sent', now(), now()
         )
         RETURNING *`,
        [msgId, room.id, sender_id, finalType, raw_content || '', !!vanish_seconds],
      );

      await this.databaseService.query(
        `UPDATE chat_rooms SET last_message_at = now() WHERE id = $1`,
        [room.id],
      );

      return {
        success: true,
        message: insertRes.rows[0],
      };
    }

    const chatRoom = this.resolveChatRoom(conversationId);
    if (!chatRoom) {
      throw new NotFoundException('Chat room not found');
    }
    const room_id = chatRoom.id;
    const match = chatRoom.match_id ? db.matches.get(chatRoom.match_id) : null;
    const matchedDate = match ? new Date(match.matched_at).getTime() : Date.now();
    const activeDays = Math.floor((Date.now() - matchedDate) / (1000 * 60 * 60 * 24));
    const messagePairCount = db.messages.filter((m) => m.room_id === room_id).length;

    const guard = this.contactGuard.check(raw_content || '', activeDays, messagePairCount);
    if (guard.blocked) {
      throw new HttpException(
        {
          error: 'CONTACT_GUARD_VIOLATION',
          reason: guard.reason,
          detected_type: guard.detected,
          strike_count: 0,
          unlock_rule: 'Unlocks after 3 days of matching or 20 message pairs exchanged.',
        },
        HttpStatus.UNPROCESSABLE_ENTITY,
      );
    }

    const newMsg = {
      id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
      room_id,
      sender_id,
      message_type: (message_type || 'text') as any,
      raw_content: raw_content || '',
      is_view_once: !!vanish_seconds,
      scan_status: 'clean' as const,
      is_flagged: false,
      is_message_pinned: false,
      status: 'sent' as const,
      sent_at: new Date().toISOString(),
      created_at: new Date().toISOString(),
    };
    db.messages.push(newMsg);
    chatRoom.last_message_at = newMsg.created_at;

    return { success: true, message: newMsg };
  }

  async getIcebreakers() {
    if (this.databaseService?.isConnected) {
      try {
        const res = await this.databaseService.query(
          `SELECT id, prompt_text AS text, prompt_type
           FROM prompts_master
           WHERE is_active = true
           ORDER BY created_at ASC`,
        );
        return { success: true, icebreakers: res.rows };
      } catch (err: any) {
        this.logger.debug(`getIcebreakers DB error: ${err.message}`);
      }
    }

    return {
      success: true,
      icebreakers: [
        { id: 'ib_1', text: 'Two truths and a lie about your weekend...' },
        { id: 'ib_2', text: 'Your ideal first coffee or dinner spot in town?' },
        { id: 'ib_3', text: 'One song that instantly puts you in a good mood?' },
      ],
    };
  }

  async getCallHistory(conversationId: string, userId?: string) {
    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(conversationId);
      if (!room) {
        throw new NotFoundException('Conversation not found');
      }

      const callsRes = await this.databaseService.query(
        `SELECT *
         FROM call_sessions
         WHERE (caller_user_id = $1 OR callee_user_id = $1)
           AND ($2::uuid IS NULL OR match_id = $2::uuid)
         ORDER BY created_at DESC
         LIMIT 50`,
        [userId, room.match_id || null],
      );

      return {
        success: true,
        conversation_id: room.id,
        calls: callsRes.rows,
      };
    }

    const chatRoom = this.resolveChatRoom(conversationId);
    if (!chatRoom) {
      throw new NotFoundException('Conversation not found');
    }
    const userCalls = Array.from(db.calls.values()).filter(
      (call) =>
        (call.caller_user_id === userId || call.callee_user_id === userId) &&
        (chatRoom.match_id ? call.match_id === chatRoom.match_id : true),
    );
    return { success: true, conversation_id: conversationId, calls: userCalls };
  }

  async initiateCall(
    conversationId: string,
    userId: string,
    callType: 'audio' | 'video',
    durationSeconds?: number,
  ) {
    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(conversationId);
      if (!room) {
        throw new NotFoundException('Conversation not found');
      }

      let counterpartId = '';
      if (room.match_id) {
        const mRes = await this.databaseService.query(
          `SELECT user_a_id, user_b_id FROM matches WHERE id = $1 LIMIT 1`,
          [room.match_id],
        );
        if (mRes.rows.length > 0) {
          counterpartId =
            mRes.rows[0].user_a_id === userId ? mRes.rows[0].user_b_id : mRes.rows[0].user_a_id;
        }
      } else {
        counterpartId =
          room.request_sender_id === userId
            ? room.request_receiver_id || ''
            : room.request_sender_id || '';
      }

      const callId = crypto.randomUUID();
      const livekitRoomName = `room_${callId}`;

      await this.databaseService.query(
        `INSERT INTO call_sessions (
           id, livekit_room_name, caller_user_id, callee_user_id, match_id,
           call_type, is_random_blind_call, status, duration_seconds,
           caller_coins_type, caller_coins, callee_coins_type, callee_coins,
           started_at, created_at
         ) VALUES (
           $1, $2, $3, $4, $5,
           $6, false, 'initiating', $7,
           'debited', 0, 'credited', 0,
           now(), now()
         )`,
        [
          callId,
          livekitRoomName,
          userId,
          counterpartId || null,
          room.match_id || null,
          callType,
          durationSeconds || 0,
        ],
      );

      return {
        success: true,
        call_id: callId,
        livekit_room_name: livekitRoomName,
        call_type: callType,
        counterpart_user_id: counterpartId,
        status: 'initiating',
      };
    }

    const chatRoom = this.resolveChatRoom(conversationId);
    if (!chatRoom) {
      throw new NotFoundException('Conversation not found');
    }
    const callId = `call_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
    const counterpartId =
      chatRoom.request_sender_id === userId
        ? chatRoom.request_receiver_id
        : chatRoom.request_sender_id;

    return {
      success: true,
      call_id: callId,
      livekit_room_name: `room_${callId}`,
      call_type: callType,
      counterpart_user_id: counterpartId,
      status: 'initiating',
    };
  }

  async chatSettingsAction(
    conversationId: string,
    userId: string,
    action: 'block' | 'restrict' | 'report' | 'unmatch',
    reason?: string,
  ) {
    if (this.databaseService?.isConnected) {
      const room = await this.resolvePostgresRoom(conversationId);
      if (!room) {
        throw new NotFoundException('Conversation not found');
      }

      let counterpartId = '';
      if (room.match_id) {
        const mRes = await this.databaseService.query(
          `SELECT user_a_id, user_b_id FROM matches WHERE id = $1 LIMIT 1`,
          [room.match_id],
        );
        if (mRes.rows.length > 0) {
          counterpartId =
            mRes.rows[0].user_a_id === userId ? mRes.rows[0].user_b_id : mRes.rows[0].user_a_id;
        }
      } else {
        counterpartId =
          room.request_sender_id === userId
            ? room.request_receiver_id || ''
            : room.request_sender_id || '';
      }

      if (action === 'block' || action === 'restrict' || action === 'report') {
        if (counterpartId) {
          await this.databaseService.query(
            `INSERT INTO user_blocks_reports (
               id, actor_user_id, target_user_id, action_type,
               reason_category, description, status, created_at
             ) VALUES (
               gen_random_uuid(), $1, $2, $3, $4, $5, $6, now()
             )`,
            [
              userId,
              counterpartId,
              action,
              'safety',
              reason || `User ${action}`,
              action === 'report' ? 'open' : 'actioned',
            ],
          );
        }

        if ((action === 'block' || action === 'restrict') && room.match_id) {
          await this.databaseService.query(
            `UPDATE matches SET status = $2 WHERE id = $1`,
            [room.match_id, action === 'block' ? 'blocked' : 'restricted'],
          );
        }

        if (action === 'block') {
          await this.databaseService.query(
            `UPDATE chat_rooms SET request_status = 'declined' WHERE id = $1`,
            [room.id],
          );
        }

        return {
          success: true,
          action,
          target_user_id: counterpartId,
          status: action === 'report' ? 'open' : 'actioned',
        };
      }

      if (action === 'unmatch') {
        if (room.match_id) {
          await this.databaseService.query(
            `UPDATE matches SET status = 'unmatched' WHERE id = $1`,
            [room.match_id],
          );
        }
        await this.databaseService.query(
          `DELETE FROM chat_rooms WHERE id = $1`,
          [room.id],
        );
        return {
          success: true,
          action: 'unmatch',
          unmatched_user_id: counterpartId,
        };
      }

      throw new HttpException('Invalid action', HttpStatus.BAD_REQUEST);
    }

    const chatRoom = this.resolveChatRoom(conversationId);
    if (!chatRoom) {
      throw new NotFoundException('Conversation not found');
    }
    const match = chatRoom.match_id ? db.matches.get(chatRoom.match_id) : null;
    if (action === 'unmatch') {
      if (match) db.matches.delete(match.id);
      db.chatRooms.delete(chatRoom.id);
      db.messages = db.messages.filter((m) => m.room_id !== chatRoom.id);
      return { success: true, action: 'unmatch' };
    }
    return { success: true, action };
  }

  async getRequests(userId: string, direction: 'incoming' | 'outgoing') {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }

    if (!this.databaseService?.isConnected) {
      return [];
    }

    const condition =
      direction === 'incoming' ? 'r.request_receiver_id = $1' : 'r.request_sender_id = $1';
    const joinCol =
      direction === 'incoming' ? 'r.request_sender_id' : 'r.request_receiver_id';

    const res = await this.databaseService.query(
      `SELECT
         r.id AS request_id,
         r.request_status,
         r.created_at,
         ${joinCol} AS counterpart_user_id,
         p.first_name,
         p.nickname,
         p.city,
         p.is_verified,
         p.avatar_object_key,
         (SELECT ph.photo_uri FROM user_photos ph
          WHERE ph.user_id = ${joinCol}
          ORDER BY ph.is_primary DESC, ph.display_order ASC LIMIT 1) AS primary_photo,
         (SELECT cm.raw_content FROM chat_messages cm
          WHERE cm.room_id = r.id
          ORDER BY cm.created_at ASC LIMIT 1) AS opening_message
       FROM chat_rooms r
       JOIN user_profiles p ON p.user_id = ${joinCol}
       WHERE ${condition}
         AND r.match_id IS NULL
         AND r.request_status = 'pending'
       ORDER BY r.created_at DESC`,
      [userId],
    );

    return res.rows.map((r) => ({
      request_id: r.request_id,
      user_id: r.counterpart_user_id,
      name: r.first_name || r.nickname || 'Member',
      city: r.city || '',
      is_verified: Boolean(r.is_verified),
      avatar: r.primary_photo || r.avatar_object_key || null,
      message: r.opening_message || '',
      created_at: r.created_at,
      status: r.request_status,
    }));
  }

  async actionOnRequest(userId: string, requestId: string, action: string) {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }
    if (!this.databaseService?.isConnected || !this.isUuid(requestId)) {
      return { success: true, request_id: requestId, action, acted_by: userId };
    }

    const roomRes = await this.databaseService.query(
      `SELECT id, request_sender_id, request_receiver_id FROM chat_rooms WHERE id = $1 LIMIT 1`,
      [requestId],
    );
    if (roomRes.rows.length === 0) {
      throw new NotFoundException('Message request not found');
    }
    const room = roomRes.rows[0];
    const normalized = (action || '').toLowerCase();

    if (normalized === 'accept' || normalized === 'accepted') {
      const userA = room.request_sender_id < room.request_receiver_id
        ? room.request_sender_id
        : room.request_receiver_id;
      const userB = room.request_sender_id < room.request_receiver_id
        ? room.request_receiver_id
        : room.request_sender_id;

      const matchRes = await this.databaseService.query(
        `INSERT INTO matches (id, user_a_id, user_b_id, status, matched_at)
         VALUES (gen_random_uuid(), $1, $2, 'active', now())
         ON CONFLICT (user_a_id, user_b_id) DO UPDATE SET status = 'active'
         RETURNING id`,
        [userA, userB],
      );
      const matchId = matchRes.rows[0]?.id;

      await this.databaseService.query(
        `UPDATE chat_rooms SET request_status = 'accepted', match_id = $2 WHERE id = $1`,
        [room.id, matchId],
      );

      return {
        success: true,
        request_id: requestId,
        match_id: matchId,
        action: 'accepted',
        acted_by: userId,
      };
    }

    await this.databaseService.query(
      `UPDATE chat_rooms SET request_status = 'declined' WHERE id = $1`,
      [room.id],
    );
    return {
      success: true,
      request_id: requestId,
      action: 'declined',
      acted_by: userId,
    };
  }
}
