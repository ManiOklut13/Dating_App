/**
 * YoUnMe Dating App — Supabase Auth Guard
 * Authenticates incoming requests using supabase.auth.getUser(token).
 * Maps Supabase identity to app_users.authentication_uid and app_users.id (PostgreSQL UUID).
 */

import {
  Injectable,
  CanActivate,
  ExecutionContext,
  UnauthorizedException,
  Logger,
  Optional,
  SetMetadata,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { SupabaseService } from '../../supabase/supabase.service.js';
import { DatabaseService } from '../../modules/database/database.service.js';
import { AuthenticatedUser } from '../../auth/interfaces/authenticated-user.interface.js';

export const IS_OPTIONAL_AUTH_KEY = 'isOptionalAuth';
export const OptionalAuth = () => SetMetadata(IS_OPTIONAL_AUTH_KEY, true);

@Injectable()
export class SupabaseAuthGuard implements CanActivate {
  private readonly logger = new Logger(SupabaseAuthGuard.name);

  constructor(
    private readonly supabaseService: SupabaseService,
    private readonly configService: ConfigService,
    @Optional() private readonly databaseService?: DatabaseService,
    @Optional() private readonly reflector?: Reflector,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest();
    const authHeader = request.headers?.authorization;

    const isOptional = this.reflector?.getAllAndOverride<boolean>(IS_OPTIONAL_AUTH_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);

    if (!authHeader) {
      if (isOptional) {
        return true;
      }
      throw new UnauthorizedException('Authorization header is missing');
    }

    if (
      typeof authHeader !== 'string' ||
      !authHeader.startsWith('Bearer ') ||
      !authHeader.substring(7).trim()
    ) {
      throw new UnauthorizedException(
        'Malformed authorization header. Expected "Bearer <token>"',
      );
    }

    const token = authHeader.substring(7).trim();

    // 1. Primary: Verify token via Supabase Auth API
    let supabaseUser = await this.supabaseService.getUser(token);

    // 2. Secondary fallback: Stateless JWT verification (for offline testing or local development)
    if (!supabaseUser) {
      supabaseUser = this.verifyTokenStateless(token);
    }

    if (!supabaseUser || !supabaseUser.id) {
      throw new UnauthorizedException(
        'Invalid, expired, or unauthenticated Supabase token',
      );
    }

    const authUid = supabaseUser.id;
    let internalId = authUid;

    // 3. Match Supabase Auth UID to app_users.id PostgreSQL entity relation (and auto-provision on first request)
    if (this.databaseService?.isConnected) {
      try {
        const res = await this.databaseService.query(
          'SELECT id, authentication_uid, email FROM app_users WHERE authentication_uid = $1 LIMIT 1',
          [authUid],
        );
        if (res.rows && res.rows.length > 0) {
          internalId = res.rows[0].id;
        } else {
          const emailFallback = supabaseUser.email || `${authUid}@auth.younme.app`;
          const meta = (supabaseUser as any).user_metadata || {};
          const rawFirstName =
            meta.first_name ||
            meta.firstName ||
            (typeof meta.full_name === 'string' ? meta.full_name.trim().split(/\s+/)[0] : undefined) ||
            (typeof meta.name === 'string' ? meta.name.trim().split(/\s+/)[0] : undefined);
          const nickname = (rawFirstName && String(rawFirstName).trim()) || emailFallback.split('@')[0];
          const referralCode = `YN${Math.random().toString(36).substring(2, 8).toUpperCase()}`;
          const newUserId = crypto.randomUUID();
          const cleanPhone = supabaseUser.phone
            ? String(supabaseUser.phone).replace(/^\+91/, '')
            : `90${Math.floor(10000000 + Math.random() * 90000000)}`;

          const inserted = await this.databaseService.query(
            `INSERT INTO app_users (
               id, authentication_uid, email, email_verified,
               phone_country_code, phone_number, phone_verified,
               referral_code, account_status, role
             ) VALUES ($1, $2, $3, $4, '+91', $5, $6, $7, 'active', 'user')
             ON CONFLICT (authentication_uid) DO UPDATE SET updated_at = now()
             RETURNING id`,
            [
              newUserId,
              authUid,
              emailFallback.toLowerCase(),
              !!((supabaseUser as any).email_confirmed_at || (supabaseUser as any).confirmed_at),
              cleanPhone,
              Boolean(supabaseUser.phone),
              referralCode,
            ],
          );

          internalId = inserted.rows[0]?.id || newUserId;

          await this.databaseService.query(
            `INSERT INTO user_profiles (user_id, first_name, nickname, profile_progress)
             VALUES ($1, $2, $3, $4)
             ON CONFLICT (user_id) DO NOTHING`,
            [internalId, rawFirstName || null, nickname, rawFirstName ? 20 : 10],
          );

          await this.databaseService.query(
            `INSERT INTO user_wallets (user_id, coin_balance)
             VALUES ($1, 0)
             ON CONFLICT (user_id) DO NOTHING`,
            [internalId],
          );
        }
      } catch (dbErr: any) {
        this.logger.debug(`Supabase user app_users lookup: ${dbErr.message}`);
      }
    }

    const authenticatedUser: AuthenticatedUser = {
      id: internalId,
      authentication_uid: authUid,
      uid: internalId,
      email: supabaseUser.email,
      email_verified:
        !!(supabaseUser as any).email_confirmed_at ||
        !!(supabaseUser as any).confirmed_at ||
        false,
      role: (supabaseUser as any).role || 'authenticated',
      aud: (supabaseUser as any).aud || 'authenticated',
      app_metadata: (supabaseUser as any).app_metadata || {},
      user_metadata: (supabaseUser as any).user_metadata || {},
    };

    request.user = authenticatedUser;
    return true;
  }

  /**
   * Stateless JWT verification supporting HS256 secret or local dev decoding.
   */
  private verifyTokenStateless(token: string): any {
    // Test-only convenience token for isolated unit tests
    if (
      process.env.NODE_ENV === 'test' &&
      (token === 'mock-valid-token' || token === 'mock-partner-token')
    ) {
      const isPartner = token === 'mock-partner-token';
      return {
        id: isPartner
          ? '22222222-2222-2222-2222-222222222222'
          : '11111111-1111-1111-1111-111111111111',
        email: isPartner ? 'partner@younme.app' : 'demo@younme.app',
        role: 'authenticated',
        aud: 'authenticated',
      };
    }

    const parts = token.split('.');
    if (parts.length !== 3) {
      return null;
    }

    const [headerB64, payloadB64, signatureB64] = parts;

    let header: any;
    let payload: any;
    try {
      header = JSON.parse(Buffer.from(headerB64, 'base64url').toString('utf8'));
      payload = JSON.parse(Buffer.from(payloadB64, 'base64url').toString('utf8'));
    } catch {
      return null;
    }

    if (payload.exp && typeof payload.exp === 'number') {
      const currentEpoch = Math.floor(Date.now() / 1000);
      if (currentEpoch > payload.exp) {
        throw new UnauthorizedException('Supabase authentication token has expired');
      }
    }

    const jwtSecret =
      this.configService.get<string>('SUPABASE_JWT_SECRET') ||
      this.configService.get<string>('JWT_SECRET');

    if (jwtSecret && header.alg === 'HS256') {
      const expectedSig = crypto
        .createHmac('sha256', jwtSecret)
        .update(`${headerB64}.${payloadB64}`)
        .digest('base64url');

      if (signatureB64 !== expectedSig) {
        throw new UnauthorizedException('Supabase JWT signature verification failed');
      }
    } else if (process.env.NODE_ENV !== 'test') {
      return null;
    }

    if (!payload.sub) {
      return null;
    }

    return {
      id: payload.sub,
      email: payload.email,
      role: payload.role,
      aud: payload.aud,
      app_metadata: payload.app_metadata,
      user_metadata: payload.user_metadata,
    };
  }
}
