-- One row is one sign-in. Remembering the token before the current one lets a
-- phone that never got the reply to a refresh try again.
ALTER TABLE "refresh_tokens" ADD COLUMN "previousToken" TEXT;
