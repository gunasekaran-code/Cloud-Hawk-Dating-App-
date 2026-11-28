-- 001: core dating tables (users, profiles, photos, swipes, matches, messages, blocks, reports, rate_limits)
-- Applied automatically by backend/src/Migrator.php. Never edit an applied migration: add a new file instead.

-- ---------- Users (login + account data) ----------
CREATE TABLE IF NOT EXISTS users (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  email           VARCHAR(190) NOT NULL,
  password_hash   VARCHAR(255) NOT NULL,
  role            ENUM('user','admin') NOT NULL DEFAULT 'user',
  is_active       TINYINT(1)   NOT NULL DEFAULT 1,
  last_login_at   DATETIME     NULL,
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

-- ---------- Public profile ----------
CREATE TABLE IF NOT EXISTS profiles (
  user_id         INT UNSIGNED PRIMARY KEY,
  display_name    VARCHAR(50)  NOT NULL,
  birth_date      DATE         NOT NULL,
  gender          ENUM('male','female','other') NOT NULL,
  interested_in   ENUM('male','female','everyone') NOT NULL,
  min_age         TINYINT UNSIGNED NOT NULL DEFAULT 18,
  max_age         TINYINT UNSIGNED NOT NULL DEFAULT 60,
  city            VARCHAR(80)  NULL,
  bio             VARCHAR(500) NULL,
  interests       VARCHAR(300) NULL,
  occupation      VARCHAR(80)  NULL,
  CONSTRAINT fk_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  KEY idx_profiles_gender (gender, interested_in)
) ENGINE=InnoDB;

-- ---------- Photos (files stored outside public access, served via API) ----------
CREATE TABLE IF NOT EXISTS photos (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id         INT UNSIGNED NOT NULL,
  file_name       CHAR(36)     NOT NULL,          -- random hex name + .jpg
  is_primary      TINYINT(1)   NOT NULL DEFAULT 0,
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_photos_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY uq_photos_file (file_name),
  KEY idx_photos_user (user_id)
) ENGINE=InnoDB;

-- ---------- Likes / passes ----------
CREATE TABLE IF NOT EXISTS swipes (
  swiper_id       INT UNSIGNED NOT NULL,
  target_id       INT UNSIGNED NOT NULL,
  action          ENUM('like','pass') NOT NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (swiper_id, target_id),
  CONSTRAINT fk_swipes_swiper FOREIGN KEY (swiper_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_swipes_target FOREIGN KEY (target_id) REFERENCES users(id) ON DELETE CASCADE,
  KEY idx_swipes_target (target_id, action)
) ENGINE=InnoDB;

-- ---------- Matches (user_a_id is always the smaller id) ----------
CREATE TABLE IF NOT EXISTS matches (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_a_id       INT UNSIGNED NOT NULL,
  user_b_id       INT UNSIGNED NOT NULL,
  is_active       TINYINT(1)   NOT NULL DEFAULT 1,
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_match_pair (user_a_id, user_b_id),
  CONSTRAINT fk_match_a FOREIGN KEY (user_a_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_match_b FOREIGN KEY (user_b_id) REFERENCES users(id) ON DELETE CASCADE,
  KEY idx_match_b (user_b_id)
) ENGINE=InnoDB;

-- ---------- Messages (only between matched users) ----------
CREATE TABLE IF NOT EXISTS messages (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  match_id        INT UNSIGNED NOT NULL,
  sender_id       INT UNSIGNED NOT NULL,
  body            VARCHAR(2000) NOT NULL,
  is_read         TINYINT(1) NOT NULL DEFAULT 0,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_msg_match  FOREIGN KEY (match_id)  REFERENCES matches(id) ON DELETE CASCADE,
  CONSTRAINT fk_msg_sender FOREIGN KEY (sender_id) REFERENCES users(id)   ON DELETE CASCADE,
  KEY idx_msg_match (match_id, id)
) ENGINE=InnoDB;

-- ---------- Blocks ----------
CREATE TABLE IF NOT EXISTS blocks (
  blocker_id      INT UNSIGNED NOT NULL,
  blocked_id      INT UNSIGNED NOT NULL,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (blocker_id, blocked_id),
  CONSTRAINT fk_block_a FOREIGN KEY (blocker_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_block_b FOREIGN KEY (blocked_id) REFERENCES users(id) ON DELETE CASCADE,
  KEY idx_block_b (blocked_id)
) ENGINE=InnoDB;

-- ---------- Reports (for moderation) ----------
CREATE TABLE IF NOT EXISTS reports (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reporter_id     INT UNSIGNED NOT NULL,
  reported_id     INT UNSIGNED NOT NULL,
  reason          ENUM('fake','harassment','spam','inappropriate','underage','other') NOT NULL,
  details         VARCHAR(500) NULL,
  status          ENUM('open','reviewed','closed') NOT NULL DEFAULT 'open',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rep_a FOREIGN KEY (reporter_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_rep_b FOREIGN KEY (reported_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Rate limiting (brute-force protection) ----------
CREATE TABLE IF NOT EXISTS rate_limits (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bucket          VARCHAR(64)  NOT NULL,   -- e.g. sha256("login:" . ip)
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_rl_bucket (bucket, created_at)
) ENGINE=InnoDB;
