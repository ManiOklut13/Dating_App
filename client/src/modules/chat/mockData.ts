import { ChatConversation, MessageRequest, SentRequest, CallRecord, ChatSettings, ChatMessage } from './types';

export const INITIAL_CONVERSATIONS: ChatConversation[] = [];

export const INITIAL_MESSAGES_MAP: Record<string, ChatMessage[]> = {};

export const INITIAL_RECEIVED_REQUESTS: MessageRequest[] = [];

export const INITIAL_SENT_REQUESTS: SentRequest[] = [];

export const INITIAL_CALL_HISTORY: CallRecord[] = [];

export const INITIAL_CHAT_SETTINGS: ChatSettings = {
  who_can_message: 'matches',
  show_online_status: true,
  read_receipts: true,
  dm_notifications: true,
  call_alerts: true,
  sound_effects: true,
  dark_mode: true,
  blocked_users: [],
  restricted_users: [],
};

export const ICEBREAKER_PROMPTS = [
  'What is your ideal weekend?',
  'What music do you love?',
  'Which country would you like to visit?',
  'Movies or travel?',
  'What is your favorite hobby?',
  'Best hidden cafe in town?',
  'What is the most adventurous thing you have ever done?',
  'What are your top 3 comfort foods?',
];

export const DEMO_GIFS = [
  { id: 'gif-1', title: 'Coffee Cheers', url: 'https://media.giphy.com/media/l41lI4bYmcsPJX9Go/giphy.gif' },
  { id: 'gif-2', title: 'Happy Dance', url: 'https://media.giphy.com/media/blSTtZehjAZ8I/giphy.gif' },
  { id: 'gif-3', title: 'Sparkles Vibe', url: 'https://media.giphy.com/media/26AHONQ99Rn7jsMaQ/giphy.gif' },
  { id: 'gif-4', title: 'Cute Wave', url: 'https://media.giphy.com/media/3o7TKMt1VVNkHV2PaE/giphy.gif' },
  { id: 'gif-5', title: 'Mind Blown', url: 'https://media.giphy.com/media/26ufdipQqU2lhNA4g/giphy.gif' },
];

export const DEMO_STICKERS = [
  { id: 'sticker-coffee', label: 'Coffee Date? ☕', emoji: '☕' },
  { id: 'sticker-superlike', label: 'Super Like! 💖', emoji: '💖' },
  { id: 'sticker-vibe', label: 'Vibe Check Passed ✨', emoji: '✨' },
  { id: 'sticker-thinking', label: 'Thinking of you 🌸', emoji: '🌸' },
  { id: 'sticker-cheers', label: 'Cheers to us! 🥂', emoji: '🥂' },
  { id: 'sticker-fire', label: 'Looking Fire 🔥', emoji: '🔥' },
];

export const WALLPAPER_THEMES = [
  { id: 'cyber-dark', label: 'Instagram Dark', bg: '#000000', gradient: 'none' },
  { id: 'sunset-flame', label: 'Warm Rose', bg: '#121212', gradient: 'none' },
  { id: 'neon-violet', label: 'Deep Slate', bg: '#0F1115', gradient: 'none' },
  { id: 'ocean-emerald', label: 'Clean Forest', bg: '#0D1412', gradient: 'none' },
  { id: 'midnight-velvet', label: 'Midnight', bg: '#0A0A0C', gradient: 'none' },
];

export const PROHIBITED_WORDS = [
  'abuse',
  'idiot',
  'stupid',
  'scam',
  'fake',
  'bastard',
  'hate',
  'harass',
  'threat',
];
