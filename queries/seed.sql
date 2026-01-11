
--- Run this file to seed the database with some initial data.

--- app_user | params: username (unique), display_name | hidden params: user_id, created_at
INSERT INTO app_user (username, display_name) VALUES
    ('alice', 'Alice Wonderland'),
    ('bob', 'Bob Builder'),
    ('charlie', 'Charlie Chaplin'),
    ('carol',  'Carol Burnett'),
    ('dave',   'David Lee Roth'),
    ('diana', 'Diana Prince'),
    ('eve', 'Eve Online'),
    ('erin',   'Erin Brockovich'),
    ('frank',  'Frank Herbert'),
    ('grace',  'Grace Jones'),
    ('heidi',  'Heidi Klum'),
    ('ivan',   'Ivan the Terrible'),
    ('judy',   'Judge Judy'),
    ('kate',   'Kate Spade'),
    ('lisa',   'Lisa Wonderland'),
    ('mikaelmikael', 'Mikael Mikael'),
    ('nancy',  'Nancy Drew'),
    ('olivia', 'Olivia Wilde'),
    ('peter',  'Peter Parker'),
    ('quinn',  'Quinn Flynn'),
    ('roger',  'Roger Rabbit'),
    ('sally',  'Sally Smith'),
    ('tom',    'Tom Amos'),
    ('victor', 'Victor Gyökeres'),
    ('erling', 'Erling Haaland'),
    ('alfie', 'Alf-Inge Haaland');

--- roles initializer | params: role_name (unique), inherited_role_id (optional)
INSERT INTO role (role_name, inherited_role_id) VALUES
    ('member', NULL),
    ('moderator', NULL),
    ('admin', NULL),
    ('owner', NULL);

--- update inherited_role_id for all roles in additive hierarchy: owner -> admin -> moderator -> member
UPDATE role r
    SET inherited_role_id = parent.role_id
    FROM role parent
    WHERE (r.role_name = 'moderator' AND parent.role_name = 'member') OR
        (r.role_name = 'admin' AND parent.role_name = 'moderator') OR
        (r.role_name = 'owner' AND parent.role_name = 'admin');

--- permissions | params: key (unique) -> value (description)
INSERT INTO permission (permission_key, permission_value) VALUES
    ('read_messages',          'Can read messages in a channel'),
    ('send_messages',          'Can send messages in a channel'),
    ('delete_others_messages', 'Can delete other users messages'),
    ('manage_members',         'Can add/remove members'),
    ('manage_channel',         'Can update channel settings');

--- role_permission | params: role_id, permission_id
--- role -> permission mappings (select role and permission id, inner join and link to junction table for RBAC roles)
--- member: read_messages, send_messages
INSERT INTO role_permission (role_id, permission_id)
    SELECT r.role_id, p.permission_id
    FROM role AS r
    Join permission AS p ON p.permission_key IN ('read_messages', 'send_messages')
    WHERE r.role_name = 'member';

--- moderator: read_messages, send_messages, delete_others_messages
INSERT INTO role_permission (role_id, permission_id)
    SELECT r.role_id, p.permission_id
    FROM role AS r
    Join permission AS p ON p.permission_key IN ('delete_others_messages')
    WHERE r.role_name = 'moderator';

--- admin: read_messages, send_messages, delete_others_messages, manage_members
INSERT INTO role_permission (role_id, permission_id)
    SELECT r.role_id, p.permission_id
    FROM role AS r
    Join permission AS p ON p.permission_key IN ('manage_members')
    WHERE r.role_name = 'admin';

--- owner: read_messages, send_messages, delete_others_messages, manage_members, manage_channel
INSERT INTO role_permission (role_id, permission_id)
    SELECT r.role_id, p.permission_id
    FROM role r
    Join permission p ON p.permission_key IN ('manage_channel')
    WHERE r.role_name = 'owner';

--- channel | params: slug (unique), title, channel_type ("enum": public, private, DM), is_private
INSERT INTO channel (slug, title, channel_type, is_private, created_by_user_id)
SELECT v.slug, v.title, v.channel_type, v.is_private, u.user_id
FROM (VALUES
    (1, 'general', 'General', 'public', FALSE, 'alice'),
    (2, 'random', 'Random', 'public', FALSE, 'bob'),
    (3, 'staff', 'Staff', 'private', TRUE, 'carol'),
    (4, 'dm-alice-bob', 'DM: Alice/Bob', 'DM', TRUE, 'alice'),
    (5, 'dm-carol-dave', 'DM: Carol/Dave', 'DM', TRUE, 'carol'),
    (6, 'dm-erling-alfie', 'DM: Haaland', 'DM', TRUE, 'erling')
) AS v(sort_key, slug, title, channel_type, is_private, owner_username)
JOIN app_user u ON u.username = v.owner_username
ORDER BY v.sort_key; --- sort channels by sort_key, since otherwise the channels will have wrong IDs serialized. This is to ensure a correct sorting order.


--- DM threads ordered pairs user_a < user_b
INSERT INTO dm_thread (channel_id, user_a_id, user_b_id)
SELECT c.channel_id,
       LEAST(u1.user_id, u2.user_id) AS user_a_id,
       GREATEST(u1.user_id, u2.user_id) AS user_b_id
FROM (VALUES
    ('dm-alice-bob','alice','bob'),
    ('dm-carol-dave','carol','dave'),
    ('dm-erling-alfie','erling','alfie')
) AS v(slug, username_a, username_b)
JOIN channel c ON c.slug = v.slug
JOIN app_user u1 ON u1.username = v.username_a
JOIN app_user u2 ON u2.username = v.username_b;

--- channel_member | params: channel_id, user_id, nickname (optional)
--- general channel: all registered users
INSERT INTO channel_member (channel_id, user_id, nickname)
    SELECT (SELECT channel_id FROM channel WHERE slug='general'), user_id, NULL FROM app_user;

--- random channel: some users
INSERT INTO channel_member (channel_id, user_id, nickname)
    SELECT (SELECT channel_id FROM channel WHERE slug='random'), user_id,
        CASE WHEN username = 'alice' THEN 'Ally' END
    FROM app_user WHERE username IN ('alice', 'bob', 'grace', 'heidi', 'mikaelmikael', 'erling');

--- private staff channel: carol, erin, judy
INSERT INTO channel_member (channel_id, user_id)
    SELECT (SELECT channel_id FROM channel WHERE slug='staff'), user_id
    FROM app_user WHERE username IN ('carol', 'erin', 'judy');

--- all users in dm-threads (2 members per thread)
INSERT INTO channel_member (channel_id, user_id)
SELECT dt.channel_id, dt.user_a_id FROM dm_thread dt
UNION ALL
SELECT dt.channel_id, dt.user_b_id FROM dm_thread dt;


--- RPC membership
--- general: alice owner, bob admin, carol & dave moderators, rest members
INSERT INTO channel_member_role (channel_id, user_id, role_id)
    SELECT cm.channel_id, cm.user_id,
        CASE
            WHEN au.username = 'alice' THEN (SELECT role_id FROM role WHERE role_name='owner')
            WHEN au.username = 'bob' THEN (SELECT role_id FROM role WHERE role_name='admin')
            WHEN au.username IN ('carol', 'dave') THEN (SELECT role_id FROM role WHERE role_name='moderator')
            ELSE (SELECT role_id FROM role WHERE role_name='member')
        END AS role_id
    FROM channel_member cm
    JOIN app_user au ON cm.user_id = au.user_id
    WHERE cm.channel_id = (SELECT channel_id FROM channel WHERE slug='general');

--- random: bob owner, mikaelmikael admin, erling moderator, rest members
INSERT INTO channel_member_role(channel_id, user_id, role_id)
    SELECT cm.channel_id, cm.user_id,
        CASE
            WHEN au.username = 'bob' THEN (SELECT role_id FROM role WHERE role_name='owner')
            WHEN au.username = 'mikaelmikael' THEN (SELECT role_id FROM role WHERE role_name='admin')
            WHEN au.username = 'erling' THEN (SELECT role_id FROM role WHERE role_name='moderator')
            ELSE (SELECT role_id FROM role WHERE role_name='member')
        END AS role_id
    FROM channel_member cm
    JOIN app_user au ON cm.user_id = au.user_id
    WHERE cm.channel_id = (SELECT channel_id FROM channel WHERE slug='random');

--- private chat rooms and their members are managed by their owner, no need for additional moderation.
--- staff: carol owner, rest members
INSERT INTO channel_member_role(channel_id, user_id, role_id)
    SELECT cm.channel_id, cm.user_id,
        CASE
            WHEN au.username = 'carol' THEN (SELECT role_id FROM role WHERE role_name='owner')
            ELSE (SELECT role_id FROM role WHERE role_name='member')
        END AS role_id
    FROM channel_member cm
    JOIN app_user au ON cm.user_id = au.user_id
    WHERE cm.channel_id = (SELECT channel_id FROM channel WHERE slug='staff');

--- DM threads: all members, no need for additional privileges
INSERT INTO channel_member_role(channel_id, user_id, role_id)
    SELECT cm.channel_id, cm.user_id,
        (SELECT role_id FROM role WHERE role_name='member') AS role_id
    FROM channel_member cm
    JOIN app_user au ON cm.user_id = au.user_id
    WHERE cm.channel_id IN (
        SELECT channel_id FROM channel WHERE channel_type='DM'
    );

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
