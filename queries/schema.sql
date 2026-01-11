CREATE DATABASE retro_chat;

BEGIN;

DROP VIEW IF EXISTS vw_role_permission_totals CASCADE;
DROP VIEW IF EXISTS vw_users_per_role_per_channel CASCADE;
DROP VIEW IF EXISTS vw_channel_member_counts CASCADE;

DROP TABLE IF EXISTS channel_member_role CASCADE;
DROP TABLE IF EXISTS role_permission CASCADE;
DROP TABLE IF EXISTS dm_thread CASCADE;
DROP TABLE IF EXISTS channel_member CASCADE;
DROP TABLE IF EXISTS permission CASCADE;
DROP TABLE IF EXISTS role CASCADE;
DROP TABLE IF EXISTS channel CASCADE;
DROP TABLE IF EXISTS app_user CASCADE;

--- app user table
CREATE TABLE app_user (
    user_id SERIAL PRIMARY KEY,
    username TEXT NOT NULL,
    display_name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),   --- TIMESTAMPTZ = TIMESTAMP WITH TIME ZONE, is better for applications that can have users in different timezones.

    CONSTRAINT unique_username UNIQUE (username),
    CONSTRAINT check_username_length CHECK (char_length(username) BETWEEN 3 AND 32),
    CONSTRAINT check_username_valid CHECK (username ~ '^[a-zA-Z0-9_-]+$')   --- Regular Expression (Regex) to validate approved characters in usernames. This classic regex is well known, for username validation.
);

--- channel table
CREATE TABLE channel (
    channel_id SERIAL PRIMARY KEY,
    slug TEXT NOT NULL,
    title TEXT NOT NULL,
    channel_type TEXT NOT NULL,
    is_private BOOLEAN NOT NULL DEFAULT false,
    created_by_user_id INTEGER REFERENCES app_user(user_id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_channel_slug UNIQUE (slug),
    CONSTRAINT check_channel_slug_chars CHECK (slug ~ '^[a-z0-9-]+$'),  --- Regex for validating slugs, to be URL-friendly. Lower case letters, numbers and hyphens only.
    CONSTRAINT check_channel_title_length CHECK (char_length(title) BETWEEN 3 AND 64),
    CONSTRAINT check_channel_type_valid CHECK (channel_type IN ('public', 'private', 'DM')),
    CONSTRAINT check_channel_privacy_consistent CHECK (
        (channel_type = 'public' AND is_private = false) OR
        (channel_type = 'private' AND is_private = true) OR
        (channel_type = 'DM' AND is_private = true)
    )
);

--- users N <-> N channels, junction table
CREATE TABLE channel_member (
    channel_id INTEGER NOT NULL REFERENCES channel(channel_id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES app_user(user_id) ON DELETE CASCADE,
    joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    nickname TEXT NULL,     --- valfritt smeknamn

    PRIMARY KEY (channel_id, user_id),
    CONSTRAINT check_nickname_length CHECK (nickname IS NULL OR char_length(nickname) BETWEEN 2 AND 16)
);

--- DM Threads support. A DM Thread ensures a DM-channel has only two members. It is represented by a channel ID and pointing to two user IDs.
CREATE TABLE dm_thread (
    channel_id SERIAL PRIMARY KEY,
    user_a_id INTEGER NOT NULL REFERENCES app_user(user_id) ON DELETE CASCADE,
    user_b_id INTEGER NOT NULL REFERENCES app_user(user_id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT check_dm_distinct_users CHECK (user_a_id <> user_b_id),  --- Check that User A and User B are not the same. Preventing a user from creating a DM thread with him/herself.
    CONSTRAINT check_dm_ordered_pair CHECK (user_a_id < user_b_id),     --- To avoid duplicate entries, we check that User A is always smaller than User B.
    CONSTRAINT unique_dm_thread UNIQUE (user_a_id, user_b_id)           --- Make sure that the combination of users is unique in the table.
);

--- roles table
CREATE TABLE role (
    role_id SERIAL PRIMARY KEY,
    role_name TEXT NOT NULL,
    inherited_role_id INTEGER REFERENCES role(role_id) ON DELETE SET NULL,

    CONSTRAINT unique_role_name UNIQUE (role_name),
    CONSTRAINT check_role_name_length CHECK (char_length(role_name) BETWEEN 3 AND 32)
);

--- permissions table
CREATE TABLE permission (
    permission_id SERIAL PRIMARY KEY,
    permission_key TEXT NOT NULL,
    permission_value TEXT NOT NULL,     --- Description of what the permission means.

    CONSTRAINT unique_permission_key UNIQUE (permission_key),
    CONSTRAINT check_permission_key_chars CHECK (permission_key ~ '^[a-z_]+$')  --- regex: Small letters and underscores only.
);

--- roles N <-> N permissions, junction table
CREATE TABLE role_permission (
    role_id INTEGER NOT NULL REFERENCES role(role_id) ON DELETE CASCADE,
    permission_id INTEGER NOT NULL REFERENCES permission(permission_id) ON DELETE CASCADE,

    PRIMARY KEY (role_id, permission_id)
);

--- roles per channel membership. N-N-like table, but a bit different since it links to channel_member (which is itself is an N-N table)
CREATE TABLE channel_member_role (
    channel_id INTEGER NOT NULL,
    user_id  INTEGER NOT NULL,
    role_id INTEGER NOT NULL REFERENCES role(role_id) ON DELETE RESTRICT,

    PRIMARY KEY (channel_id, user_id, role_id),
    CONSTRAINT fk_cmr_member FOREIGN KEY (channel_id, user_id)
        REFERENCES channel_member(channel_id, user_id) ON DELETE CASCADE
);

--- Indexes:
CREATE INDEX idx_channel_member_user ON channel_member(user_id);
CREATE INDEX idx_channel_created_by ON channel(created_by_user_id);
CREATE INDEX idx_channel_member_role ON channel_member_role(role_id);
CREATE INDEX idx_dm_thread_users ON dm_thread(user_a_id, user_b_id);

--- Views
CREATE VIEW vw_channel_member_counts AS
SELECT c.channel_id,
       c.slug,
       c.title,
       c.channel_type,
       c.is_private,
       COUNT(cm.user_id) AS member_count
    FROM channel AS c
    LEFT JOIN channel_member AS cm USING(channel_id)
    GROUP BY c.channel_id, c.slug, c.title, c.channel_type, c.is_private;

CREATE VIEW vw_users_per_role_per_channel AS
SELECT c.channel_id,
       c.slug,
       r.role_name,
       COUNT(DISTINCT cmr.user_id) AS users_with_role
    FROM channel AS c
    JOIN channel_member_role AS cmr USING(channel_id)
    JOIN role AS r USING(role_id)
    GROUP BY c.channel_id, c.slug, r.role_name;

CREATE VIEW vw_role_permission_totals AS
SELECT r.role_id,
       r.role_name,
       COUNT(rp.permission_id) AS permission_count
    FROM role AS r
    LEFT JOIN role_permission AS rp USING(role_id)
    GROUP BY r.role_id, r.role_name;


COMMIT;