-- Migration: Add indexes on public.usertokens to support PasswordReset token lookup
-- and active token invalidation.
-- Existing table columns (id, userid, tokenhash, tokentype, expiresat, usedat, createdat)
-- are reused with TokenType = 'PasswordReset'. Existing AccountActivation tokens are unaffected.

CREATE UNIQUE INDEX IF NOT EXISTS ux_usertokens_tokenhash_tokentype
    ON public.usertokens (tokenhash, tokentype);

CREATE INDEX IF NOT EXISTS ix_usertokens_userid_tokentype_active
    ON public.usertokens (userid, tokentype)
    WHERE usedat IS NULL;
