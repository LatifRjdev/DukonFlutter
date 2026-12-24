-- Password recovery by email. Addresses already in "users" were typed in and
-- never checked, so they start out unconfirmed and receive no codes.
ALTER TYPE "OtpType" ADD VALUE 'EMAIL';
ALTER TABLE "users" ADD COLUMN "emailVerifiedAt" TIMESTAMP(3);
ALTER TABLE "otp_codes" ADD COLUMN "email" TEXT;
ALTER TABLE "otp_codes" ADD COLUMN "attempts" INTEGER NOT NULL DEFAULT 0;
