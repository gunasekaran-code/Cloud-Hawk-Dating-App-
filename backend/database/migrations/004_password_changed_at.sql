-- 004: remember when the password last changed, so older sessions are logged out
ALTER TABLE users ADD COLUMN password_changed_at DATETIME NULL AFTER password_hash;
