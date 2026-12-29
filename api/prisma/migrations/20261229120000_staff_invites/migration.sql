-- An account that a shop created for its staff and nobody has opened yet.
-- Accounts from before this stay false: an inactive one may just as well have
-- been blocked by an admin, and a shop must not be able to unblock it.
ALTER TABLE "users" ADD COLUMN "invitePending" BOOLEAN NOT NULL DEFAULT false;

CREATE TABLE "staff_invites" (
    "staffId" TEXT NOT NULL,
    "codeHash" TEXT NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "expiresAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "staff_invites_pkey" PRIMARY KEY ("staffId")
);

ALTER TABLE "staff_invites" ADD CONSTRAINT "staff_invites_staffId_fkey" FOREIGN KEY ("staffId") REFERENCES "staff"("id") ON DELETE CASCADE ON UPDATE CASCADE;
