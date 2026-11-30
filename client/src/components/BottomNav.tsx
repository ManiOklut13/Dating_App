import React from 'react';
import { Flame, Heart, MessageSquare, User } from 'lucide-react';

interface BottomNavProps {
  activeTab: string;
  setActiveTab: (tab: string) => void;
  unreadCount?: number;
}

export const BottomNav: React.FC<BottomNavProps> = ({
  activeTab,
  setActiveTab,
  unreadCount = 0,
}) => {
  // STRICTLY 4 TABS: Home, Connect, Chat, Profile
  const navItems = [
    { id: 'discovery', label: 'Home', icon: Flame },
    { id: 'connect', label: 'Connect', icon: Heart },
    { id: 'chat', label: 'Chat', icon: MessageSquare, badge: unreadCount },
    { id: 'profile', label: 'Profile', icon: User },
  ];

  return (
    <nav
      id="bottom-navigation-bar"
      className="bottom-nav"
      aria-label="Bottom Navigation"
      style={{
        height: '60px',
        backgroundColor: '#111318',
        borderTop: '1px solid rgba(255, 255, 255, 0.08)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-around',
        zIndex: 50,
        position: 'relative',
        boxSizing: 'border-box',
      }}
    >
      {navItems.map((item) => {
        const Icon = item.icon;
        const isActive = activeTab === item.id;
        const hasBadge = !!item.badge && item.badge > 0;

        return (
          <button
            key={item.id}
            id={`nav-btn-${item.id}`}
            type="button"
            onClick={() => setActiveTab(item.id)}
            style={{
              flex: 1,
              height: '100%',
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              justifyContent: 'center',
              gap: '3px',
              background: 'transparent',
              border: 'none',
              cursor: 'pointer',
              color: isActive ? '#f8fafc' : '#94a3b8',
              position: 'relative',
              padding: '6px 0',
              transition: 'all 0.15s ease',
            }}
          >
            {/* Top Indicator Line */}
            {isActive && (
              <span
                style={{
                  position: 'absolute',
                  top: 0,
                  width: '24px',
                  height: '2.5px',
                  borderRadius: '0 0 2px 2px',
                  background: '#f43f5e',
                }}
              />
            )}

            <div style={{ position: 'relative', display: 'inline-flex', alignItems: 'center', justifyContent: 'center' }}>
              <Icon
                size={19}
                color={isActive ? '#f43f5e' : '#94a3b8'}
                strokeWidth={isActive ? 2.3 : 1.8}
              />
              {hasBadge && (
                <span
                  id="chats-unread-badge"
                  style={{
                    position: 'absolute',
                    top: '-5px',
                    right: '-8px',
                    background: '#ff2d55',
                    color: '#ffffff',
                    fontSize: '9px',
                    fontWeight: 800,
                    minWidth: '15px',
                    height: '15px',
                    borderRadius: '999px',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    padding: '0 4px',
                    border: '1.5px solid #111318',
                  }}
                >
                  {item.badge}
                </span>
              )}
            </div>

            <span
              style={{
                fontSize: '11px',
                fontWeight: isActive ? 700 : 500,
                color: isActive ? '#f8fafc' : '#94a3b8',
                letterSpacing: '-0.1px',
              }}
            >
              {item.label}
            </span>
          </button>
        );
      })}
    </nav>
  );
};
