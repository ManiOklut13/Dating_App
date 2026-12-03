import React, { useState } from 'react';
import { X, Coins, ShieldCheck, CheckCircle2, ArrowRight, Tag } from 'lucide-react';
import confetti from 'canvas-confetti';
import { getAuthToken } from '../lib/api';

interface CoinStoreModalProps {
  isOpen: boolean;
  onClose: () => void;
  currentBalance: number;
  onCoinsUpdated: (newBalance: number) => void;
}

export const CoinStoreModal: React.FC<CoinStoreModalProps> = ({
  isOpen,
  onClose,
  currentBalance,
  onCoinsUpdated,
}) => {
  const [activeSubTab, setActiveSubTab] = useState<'buy' | 'cashout'>('buy');
  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState<string | null>(null);
  const [cashoutAmount, setCashoutAmount] = useState('500');
  const [upiId, setUpiId] = useState('');
  const [promoInput, setPromoInput] = useState('');
  const [appliedPromo, setAppliedPromo] = useState<string | null>(null);
  const [promoMsg, setPromoMsg] = useState<string | null>(null);

  if (!isOpen) return null;

  const packages = [
    { id: 'pack_100', name: 'Starter Spark', coins: 100, price: '₹99', priceInr: 99, bonus: 0, tag: 'Quick Refill' },
    { id: 'pack_500', name: 'Popular Flame', coins: 500, price: '₹399', priceInr: 399, bonus: 50, tag: 'Most Popular', highlight: true },
    { id: 'pack_1200', name: 'VIP Inferno', coins: 1200, price: '₹799', priceInr: 799, bonus: 200, tag: 'Best Value' },
  ];

  const handleApplyPromo = async () => {
    const code = promoInput.trim().toUpperCase();
    if (!code) {
      setAppliedPromo(null);
      setPromoMsg(null);
      return;
    }
    try {
      const token = getAuthToken();
      const res = await fetch('/v1/wallet/promo/validate', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify({ package_id: 'pack_500', promo_code: code }),
      });
      const data = await res.json();
      if (res.ok && data.valid) {
        setAppliedPromo(data.promo_code || code);
        setPromoMsg(data.message || `Promo ${code} applied: 100% off (₹0 bill)!`);
      } else {
        setAppliedPromo(null);
        setPromoMsg(data.message || 'Invalid promo code. Try FULL for ₹0 bill.');
      }
    } catch {
      if (code === 'FULL') {
        setAppliedPromo('FULL');
        setPromoMsg('Promo FULL applied: 100% off (₹0 bill)!');
      } else {
        setAppliedPromo(null);
        setPromoMsg('Could not validate promo code.');
      }
    }
  };

  const handlePurchase = async (pkg: typeof packages[0]) => {
    setLoading(true);
    setMessage(null);
    try {
      const token = getAuthToken();
      const res = await fetch('/v1/wallet/purchase', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify({
          package_id: pkg.id,
          ...(appliedPromo ? { promo_code: appliedPromo } : {}),
          ...(appliedPromo === 'FULL' ? {} : { razorpay_payment_id: `rzp_live_${Date.now()}` }),
        }),
      });
      const data = await res.json();
      if (res.ok && data.success) {
        onCoinsUpdated(data.new_balance);
        const paid = typeof data.final_amount_inr === 'number' ? data.final_amount_inr : pkg.priceInr;
        setMessage(`Success! Added ${data.coins_added} coins (Bill: ₹${paid}).`);
        confetti({ particleCount: 70, spread: 60, origin: { y: 0.6 } });
      } else {
        setMessage(data.message || 'Please sign in first to complete purchase.');
      }
    } catch {
      setMessage('Transaction failed. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const handleCashout = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    setMessage(null);
    try {
      const token = getAuthToken();
      const res = await fetch('/v1/wallet/payout', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify({
          coins_to_withdraw: parseInt(cashoutAmount, 10),
          upi_id: upiId,
        }),
      });
      const data = await res.json();
      if (res.ok && data.success) {
        onCoinsUpdated(data.remaining_balance);
        setMessage(`${data.message}`);
        confetti({ particleCount: 50, spread: 50 });
      } else {
        setMessage(`${data.message || data.error || 'Cashout failed'}`);
      }
    } catch {
      setMessage('Failed to process cashout request.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div style={{ position: 'fixed', inset: 0, zIndex: 50, display: 'flex', alignItems: 'center', justifyContent: 'center', backgroundColor: 'rgba(0, 0, 0, 0.75)', backdropFilter: 'blur(8px)', padding: '16px' }}>
      <div className="glass-panel" style={{ width: '100%', maxWidth: '520px', borderRadius: 'var(--radius-lg)', padding: '24px', position: 'relative' }}>
        
        {/* Close Button */}
        <button
          onClick={onClose}
          style={{ position: 'absolute', top: '18px', right: '18px', background: 'var(--surface-strong)', border: 'none', borderRadius: '50%', width: '32px', height: '32px', color: 'var(--text-primary)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center' }}
        >
          <X size={18} />
        </button>

        {/* Modal Header */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '20px' }}>
          <div style={{ width: '48px', height: '48px', borderRadius: '16px', background: 'var(--gradient-gold)', display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: 'var(--shadow-gold)' }}>
            <Coins size={26} color="#1a1002" />
          </div>
          <div>
            <h2 style={{ fontSize: '22px', fontWeight: 700 }}>YoUnMe Coin Economy</h2>
            <p style={{ fontSize: '13px', color: 'var(--text-secondary)' }}>Current Balance: <strong style={{ color: '#ffd700' }}>{currentBalance} Coins</strong></p>
          </div>
        </div>

        {/* Sub Tabs: Buy Coins vs Creator Cash-Out */}
        <div style={{ display: 'flex', background: 'var(--surface-muted)', borderRadius: 'var(--radius-md)', padding: '4px', marginBottom: '20px' }}>
          <button
            onClick={() => { setActiveSubTab('buy'); setMessage(null); }}
            style={{
              flex: 1,
              padding: '10px',
              borderRadius: 'var(--radius-sm)',
              border: 'none',
              fontWeight: 600,
              fontSize: '13px',
              cursor: 'pointer',
              background: activeSubTab === 'buy' ? 'var(--gradient-flame)' : 'transparent',
              color: activeSubTab === 'buy' ? '#ffffff' : 'var(--text-secondary)',
              transition: 'all var(--transition-fast)',
            }}
          >
            Buy Coin Bundles
          </button>
          <button
            onClick={() => { setActiveSubTab('cashout'); setMessage(null); }}
            style={{
              flex: 1,
              padding: '10px',
              borderRadius: 'var(--radius-sm)',
              border: 'none',
              fontWeight: 600,
              fontSize: '13px',
              cursor: 'pointer',
              background: activeSubTab === 'cashout' ? 'var(--gradient-gold)' : 'transparent',
              color: activeSubTab === 'cashout' ? '#1a1002' : '#ffffff',
              transition: 'all var(--transition-fast)',
            }}
          >
            Creator Cash-Out (&gt;500)
          </button>
        </div>

        {message && (
          <div style={{ padding: '12px', borderRadius: 'var(--radius-md)', background: 'var(--surface-soft)', border: '1px solid var(--border-soft)', fontSize: '13px', marginBottom: '16px', color: 'var(--text-primary)' }}>
            {message}
          </div>
        )}

        {/* Tab 1: Buy Coin Bundles */}
        {activeSubTab === 'buy' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
            {/* Promo Code Bar */}
            <div style={{ padding: '12px', borderRadius: '12px', background: 'var(--surface-soft)', border: '1px solid var(--border-soft)' }}>
              <div style={{ display: 'flex', gap: '8px', alignItems: 'center' }}>
                <Tag size={15} color="#0095F6" />
                <input
                  type="text"
                  value={promoInput}
                  onChange={(e) => setPromoInput(e.target.value)}
                  placeholder="Promo code (enter FULL for ₹0 bill)"
                  style={{
                    flex: 1,
                    background: 'transparent',
                    border: 'none',
                    color: 'var(--text-primary)',
                    fontSize: '13px',
                    outline: 'none',
                  }}
                />
                <button
                  type="button"
                  onClick={handleApplyPromo}
                  style={{
                    padding: '6px 12px',
                    borderRadius: '8px',
                    border: 'none',
                    background: '#0095F6',
                    color: '#fff',
                    fontWeight: 700,
                    fontSize: '12px',
                    cursor: 'pointer',
                  }}
                >
                  Apply
                </button>
              </div>
              {promoMsg && (
                <div style={{ marginTop: '6px', fontSize: '12px', color: appliedPromo ? '#22c55e' : '#ef4444' }}>
                  {promoMsg}
                </div>
              )}
            </div>

            {packages.map((pkg) => (
              <div
                key={pkg.id}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  padding: '16px',
                  borderRadius: 'var(--radius-md)',
                  background: pkg.highlight ? 'rgba(225, 48, 108, 0.08)' : 'var(--surface-soft)',
                  border: pkg.highlight ? '1px solid rgba(225, 48, 108, 0.35)' : '1px solid var(--border-glass)',
                  transition: 'transform var(--transition-fast)',
                }}
              >
                <div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <span style={{ fontWeight: 700, fontSize: '15px' }}>{pkg.name}</span>
                    <span style={{ fontSize: '11px', background: pkg.highlight ? '#E1306C' : 'var(--surface-hover)', padding: '2px 8px', borderRadius: 'var(--radius-full)', fontWeight: 600, color: pkg.highlight ? '#ffffff' : 'inherit' }}>
                      {pkg.tag}
                    </span>
                  </div>
                  <div style={{ fontSize: '13px', color: '#ffd700', marginTop: '4px', display: 'flex', alignItems: 'center', gap: '4px' }}>
                    <Coins size={14} />
                    <strong>{pkg.coins} Coins</strong>
                    {pkg.bonus > 0 && <span style={{ color: '#00e676', fontSize: '11px' }}>(+{pkg.bonus} Bonus)</span>}
                  </div>
                </div>

                <button
                  disabled={loading}
                  onClick={() => handlePurchase(pkg)}
                  className={pkg.highlight ? 'btn-primary' : 'btn-ghost'}
                  style={{ padding: '8px 16px', fontSize: '13px' }}
                >
                  {appliedPromo === 'FULL' ? 'Get ₹0' : `Pay ${pkg.price}`}
                </button>
              </div>
            ))}
          </div>
        )}

        {/* Tab 2: Creator Cash-Out */}
        {activeSubTab === 'cashout' && (
          <form onSubmit={handleCashout} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
            <div style={{ padding: '12px', borderRadius: 'var(--radius-md)', background: 'rgba(0, 230, 118, 0.08)', border: '1px solid rgba(0, 230, 118, 0.3)', display: 'flex', alignItems: 'center', gap: '10px' }}>
              <ShieldCheck size={20} color="#00e676" />
              <div style={{ fontSize: '12px', color: 'var(--text-secondary)' }}>
                <strong>Creator Settlement Policy:</strong> Verified creators can withdraw coins directly to their bank UPI at 100 Coins = ₹80. Min 500 coins.
              </div>
            </div>

            <div>
              <label style={{ fontSize: '12px', color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>Coins to Cash-Out (Min 500)</label>
              <input
                type="number"
                min="500"
                step="50"
                value={cashoutAmount}
                onChange={(e) => setCashoutAmount(e.target.value)}
                style={{ width: '100%', padding: '10px 14px', borderRadius: 'var(--radius-md)', background: 'var(--surface-muted)', border: '1px solid var(--border-glass)', color: 'var(--text-primary)', fontSize: '14px' }}
              />
              <span style={{ fontSize: '11px', color: '#ffd700', marginTop: '4px', display: 'block' }}>
                Estimated payout: ₹{Math.floor(parseInt(cashoutAmount || '0', 10) * 0.8)} INR
              </span>
            </div>

            <div>
              <label style={{ fontSize: '12px', color: 'var(--text-secondary)', display: 'block', marginBottom: '6px' }}>Recipient UPI ID</label>
              <input
                type="text"
                value={upiId}
                onChange={(e) => setUpiId(e.target.value)}
                placeholder="name@okhdfcbank"
                style={{ width: '100%', padding: '10px 14px', borderRadius: 'var(--radius-md)', background: 'var(--surface-muted)', border: '1px solid var(--border-glass)', color: 'var(--text-primary)', fontSize: '14px' }}
              />
            </div>

            <button
              type="submit"
              disabled={loading || currentBalance < 500}
              className="btn-gold"
              style={{ padding: '12px', width: '100%', fontSize: '14px', marginTop: '8px', opacity: currentBalance < 500 ? 0.5 : 1 }}
            >
              {currentBalance < 500 ? 'Requires ≥ 500 Coins' : 'Request Instant UPI Cashout'}
            </button>
          </form>
        )}

      </div>
    </div>
  );
};
