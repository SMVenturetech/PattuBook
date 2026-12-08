export interface Env {
  DB: D1Database;
  JWT_SECRET: string;
  RESEND_API_KEY?: string;
  RESEND_FROM?: string;
}

export type PlanKind = 'free' | 'pro';

export type LangCode = 'en' | 'ml' | 'ta' | 'hi' | '';

export interface UserRow {
  id: string;
  name: string;
  shop_name?: string;
  phone?: string;
  upi_id?: string;
  email: string;
  password_hash: string;
  pin_hash?: string;
  preferred_lang?: string;
  plan: PlanKind;
  plan_expires_at: string | null;
  created_at: string;
}

export interface PublicUser {
  id: string;
  name: string;
  shopName: string;
  phone: string;
  upiId: string;
  hasPin: boolean;
  preferredLang: LangCode;
  email: string;
  plan: PlanKind;
  planExpiresAt: string | null;
  createdAt: string;
}

export interface ShopRow {
  user_id: string;
  shop_name: string;
  phone: string;
  upi_id: string;
  updated_at: string;
}

export interface PartyRow {
  id: string;
  user_id: string;
  party_type: 'customer' | 'vendor';
  name: string;
  phone: string;
  note: string;
  due_type: 'none' | 'monthly_day' | 'weekly_day';
  due_day: number;
  created_at: string;
  updated_at: string;
  deleted_at: string | null;
}

export interface LedgerEntryRow {
  id: string;
  user_id: string;
  party_id: string;
  entry_type: 'credit' | 'payment';
  amount_paise: number;
  item_details: string;
  qty_note: string;
  payment_mode: string;
  bill_photo_base64?: string;
  created_at: string;
  updated_at: string;
  deleted_at: string | null;
}

export interface OtpRow {
  id: string;
  user_id?: string;
  email: string;
  otp_hash: string;
  expires_at: string;
  attempts: number;
  used_at: string | null;
  created_at: string;
}
