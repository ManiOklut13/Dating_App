/**
 * YoUnMe Dating App — Home Service
 * PostgreSQL-backed engagement feed, daily streaks, and spin-wheel rewards.
 */

import { Injectable, HttpException, HttpStatus, Optional } from '@nestjs/common';
import { DatabaseService } from '../database/database.service.js';
import { WalletService } from '../wallet/wallet.service.js';
import { DiscoveryService } from '../discovery/discovery.service.js';
import { db } from '../../database/db.js';

@Injectable()
export class HomeService {
  private readonly userStreaks = new Map<
    string,
    { current_streak: number; last_spin: string }
  >();

  constructor(
    @Optional() private readonly databaseService?: DatabaseService,
    @Optional() private readonly walletService?: WalletService,
    @Optional() private readonly discoveryService?: DiscoveryService,
  ) {}

  async getFeed(userId?: string) {
    const today = new Date().toISOString().split('T')[0];

    if (this.databaseService?.isConnected && userId) {
      const walletRes = await this.databaseService.query(
        `SELECT coin_balance, current_streak_days, longest_streak_days, last_claimed_date
         FROM user_wallets WHERE user_id = $1 LIMIT 1`,
        [userId],
      );
      const profileRes = await this.databaseService.query(
        `SELECT profile_progress FROM user_profiles WHERE user_id = $1 LIMIT 1`,
        [userId],
      );
      const promptsRes = await this.databaseService.query(
        `SELECT id, prompt_text, prompt_type FROM prompts_master WHERE is_active = true ORDER BY created_at ASC LIMIT 5`,
      );

      const walletRow = walletRes.rows[0] || {
        coin_balance: 0,
        current_streak_days: 0,
        last_claimed_date: null,
      };
      const progress = Number(profileRes.rows[0]?.profile_progress || 0);
      const currentStreak = Number(walletRow.current_streak_days || 0);
      const lastClaimed = walletRow.last_claimed_date
        ? new Date(walletRow.last_claimed_date).toISOString().split('T')[0]
        : '';
      const canSpin = lastClaimed !== today;

      let topPicks: any[] = [];
      if (this.discoveryService) {
        const deckRes = await this.discoveryService.getDeck(userId, 50);
        topPicks = (deckRes.deck || []).slice(0, 4);
      }

      return {
        success: true,
        wallet_header: {
          balance: Number(walletRow.coin_balance || 0),
          currency: 'YoUnMe Rubies',
        },
        streak: {
          current_days: currentStreak,
          fire_level: currentStreak >= 7 ? 'super_flame' : 'active_flame',
          spin_available: canSpin,
          multiplier: Math.round((1 + currentStreak * 0.1) * 10) / 10,
        },
        profile_completion_nudge: {
          percentage: progress,
          show_nudge: progress < 100,
          missing_highlight:
            progress < 70
              ? 'Complete 70% to unlock Verified Badge!'
              : 'Add more profile photos!',
        },
        icebreakers: promptsRes.rows.map((r) => ({
          id: r.id,
          prompt: r.prompt_text,
          response_type: r.prompt_type,
        })),
        top_picks: topPicks,
      };
    }

    // Unit-test / non-DB fallback (zero pre-seeded demo users)
    const uid = userId || '';
    const wallet = (uid ? db.wallets.get(uid) : null) || { coin_balance: 0 };
    const profile = uid ? db.profiles.get(uid) : null;
    const streakData = this.userStreaks.get(uid) || { current_streak: 0, last_spin: '' };
    const canSpin = streakData.last_spin !== today;

    return {
      success: true,
      wallet_header: {
        balance: wallet.coin_balance,
        currency: 'YoUnMe Rubies',
      },
      streak: {
        current_days: streakData.current_streak,
        fire_level: streakData.current_streak >= 7 ? 'super_flame' : 'active_flame',
        spin_available: canSpin,
        multiplier: Math.round((1 + streakData.current_streak * 0.1) * 10) / 10,
      },
      profile_completion_nudge: {
        percentage: profile?.profile_progress || 0,
        show_nudge: (profile?.profile_progress || 0) < 100,
        missing_highlight:
          (profile?.profile_progress || 0) < 70
            ? 'Complete 70% to unlock Verified Badge!'
            : 'Add more profile photos!',
      },
      icebreakers: [],
      top_picks: uid ? db.getNearbyCandidates(uid, 50, 4) : [],
    };
  }

  async spinWheel(userId?: string) {
    if (!userId) {
      throw new HttpException('Authenticated user_id is required', HttpStatus.UNAUTHORIZED);
    }

    const today = new Date().toISOString().split('T')[0];

    if (this.databaseService?.isConnected && this.walletService) {
      const walletRes = await this.databaseService.query(
        `SELECT current_streak_days, longest_streak_days, last_claimed_date
         FROM user_wallets WHERE user_id = $1 LIMIT 1`,
        [userId],
      );
      const row = walletRes.rows[0];
      const lastClaimed = row?.last_claimed_date
        ? new Date(row.last_claimed_date).toISOString().split('T')[0]
        : '';

      if (lastClaimed === today) {
        throw new HttpException(
          {
            error: 'SPIN_ALREADY_CLAIMED',
            message: 'Daily spin wheel already claimed today. Come back tomorrow!',
          },
          HttpStatus.BAD_REQUEST,
        );
      }

      const currentStreak = Number(row?.current_streak_days || 0);
      const nextStreak = currentStreak + 1;
      const longestStreak = Math.max(Number(row?.longest_streak_days || 0), nextStreak);

      const rewards = [10, 15, 20, 25, 50];
      const baseCoins = rewards[Math.floor(Math.random() * rewards.length)];
      const multiplier = Math.round((1 + currentStreak * 0.1) * 10) / 10;
      const awardedCoins = Math.round(baseCoins * multiplier);

      const ledger = await this.walletService.executeAtomicLedgerTransaction(
        userId,
        'incoming',
        'spin_wheel_coins_earned',
        awardedCoins,
      );

      await this.databaseService.query(
        `UPDATE user_wallets
         SET current_streak_days = $2,
             longest_streak_days = $3,
             last_claimed_date = CURRENT_DATE,
             updated_at = now()
         WHERE user_id = $1`,
        [userId, nextStreak, longestStreak],
      );

      return {
        success: true,
        base_coins: baseCoins,
        multiplier,
        awarded_coins: awardedCoins,
        new_balance: ledger.balance,
        streak_days: nextStreak,
        message: `Won ${awardedCoins} Rubies with a ${multiplier}x streak multiplier!`,
      };
    }

    const streak = this.userStreaks.get(userId) || { current_streak: 0, last_spin: '' };
    if (streak.last_spin === today) {
      throw new HttpException(
        {
          error: 'SPIN_ALREADY_CLAIMED',
          message: 'Daily spin wheel already claimed today. Come back tomorrow!',
        },
        HttpStatus.BAD_REQUEST,
      );
    }

    const rewards = [10, 15, 20, 25, 50];
    const baseCoins = rewards[Math.floor(Math.random() * rewards.length)];
    const multiplier = Math.round((1 + streak.current_streak * 0.1) * 10) / 10;
    const awardedCoins = Math.round(baseCoins * multiplier);

    streak.last_spin = today;
    streak.current_streak += 1;
    this.userStreaks.set(userId, streak);

    const result = db.executeCoinTransaction(
      userId,
      'incoming',
      'spin_wheel_coins_earned',
      awardedCoins,
    );

    return {
      success: true,
      base_coins: baseCoins,
      multiplier,
      awarded_coins: awardedCoins,
      new_balance: result.balance,
      streak_days: streak.current_streak,
      message: `Won ${awardedCoins} Rubies with a ${multiplier}x streak multiplier!`,
    };
  }
}
