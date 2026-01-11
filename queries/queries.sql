
--- Now run the queries to test the database out:

--- Check all tables to make sure they are populated

SELECT * FROM app_user;
SELECT * FROM channel;
SELECT * FROM role;
SELECT * FROM permission;

SELECT * FROM channel_member;
SELECT c.title as channel, au.username, cm.joined_at, cm.nickname, au.user_id FROM channel_member cm
    JOIN app_user au USING (user_id) JOIN channel c USING (channel_id);

SELECT * FROM dm_thread;
SELECT c.title as dm_thread, au1.username as user_a, au2.username as user_b FROM dm_thread dmt
    JOIN channel c USING (channel_id)
    JOIN app_user au1 ON au1.user_id = dmt.user_a_id
    JOIN app_user au2 ON au2.user_id = dmt.user_b_id;

SELECT * FROM role_permission;
SELECT r.role_name, p.permission_key, p.permission_value FROM role_permission rp
    JOIN role r USING (role_id) JOIN permission p USING (permission_id);

SELECT * FROM channel_member_role;
SELECT c.title as channel, au.username, r.role_name FROM channel_member_role cmr
    JOIN channel c USING (channel_id)
    JOIN app_user au USING (user_id)
    JOIN role r USING (role_id);

--- Check all views to make sure they work
SELECT * FROM vw_channel_member_counts ORDER BY channel_id;
SELECT * FROM vw_users_per_role_per_channel;
SELECT * FROM vw_role_permission_totals;


--- More queries

--- (LEFT JOIN) List all channels with creator, sorted by channel ID
SELECT c.channel_id, c.slug, c.title, c.channel_type, c.is_private,
       au.username AS created_by
    FROM channel c
    LEFT JOIN app_user au ON au.user_id = c.created_by_user_id
    ORDER BY c.channel_id;

--- (JOIN) List all members of channel 'general' sorted alphabetically
SELECT c.slug,
       au.user_id, au.username, au.display_name,
       cm.joined_at, cm.nickname
    FROM channel c
    JOIN channel_member cm USING (channel_id)
    JOIN app_user au USING (user_id)
    WHERE c.slug = 'general'
    ORDER BY cm.joined_at, au.display_name;

--- Medlemmar per kanal, sorterat efter antal medlemmar
--- (AGGREGATE + JOIN) Members per channel, sorted by member count
SELECT c.title AS channel_title, COUNT(cm.user_id) AS member_count
    FROM channel c
    JOIN channel_member cm USING (channel_id)
    GROUP BY c.title
    ORDER BY member_count DESC;

--- Lista roller för varje medlem i kanalen 'random', sorterat efter roll med högst behörighet
--- (JOIN) List roles for each member in channel 'random', sorted by highest privilege role
SELECT cm.user_id, c.slug, au.username, r.role_name
    FROM channel c
    JOIN channel_member cm USING (channel_id)
    JOIN app_user au USING (user_id)
    JOIN channel_member_role cmr USING (channel_id, user_id)
    JOIN role r USING (role_id)
    WHERE c.slug = 'random'
    ORDER BY r.role_id DESC;

--- Test to get one of the views declared in schema.sql
SELECT * FROM vw_users_per_role_per_channel
    ORDER BY slug, users_with_role DESC, role_name;

--- (AGGREGATE + JOIN) List members per channel and role, sorted by channel ID and highest privilege role, excluding DM channels
SELECT c.title AS channel, r.role_name, COUNT(cm.user_id) AS user_count
FROM channel c
    JOIN channel_member cm USING (channel_id)
    JOIN channel_member_role cmr USING (channel_id, user_id)
    JOIN role r USING (role_id)
    WHERE c.channel_type != 'DM'
    GROUP BY c.channel_id, c.title, r.role_name, r.role_id
    ORDER BY c.channel_id, c.title, r.role_id DESC, r.role_name;

--- (JOIN) List all channels where user 'bob' is a member
SELECT au.username,
       c.slug, c.title, c.channel_type, c.is_private,
       cm.joined_at, cm.nickname
    FROM app_user au
    JOIN channel_member cm USING (user_id)
    JOIN channel c USING (channel_id)
    WHERE au.username = 'bob'
    ORDER BY c.channel_id;

--- (DM query + JOIN) Find a DM channel with members 'alice' and 'bob' (if it exists)
SELECT
    c.channel_id,
    c.slug,
    c.title
FROM dm_thread d
    JOIN channel c ON c.channel_id = d.channel_id
    JOIN app_user ua ON ua.user_id = d.user_a_id
    JOIN app_user ub ON ub.user_id = d.user_b_id
WHERE (ua.username, ub.username) IN (('alice','bob'), ('bob','alice'));


--- (RECURSIVE + UNION) List all permissions inherited by role 'owner' through role hierarchy with a recursive query
WITH RECURSIVE role_chain AS (
    SELECT r.role_id, r.role_name, r.inherited_role_id,
           0 AS depth
    FROM role r
    WHERE r.role_name = 'owner'

    UNION ALL

    SELECT parent.role_id, parent.role_name, parent.inherited_role_id,
           rc.depth + 1
    FROM role parent JOIN role_chain rc ON parent.role_id = rc.inherited_role_id
)
    SELECT DISTINCT rc.depth, rc.role_name AS from_role,
                    p.permission_key, p.permission_value
        FROM role_chain as rc
        JOIN role_permission rp USING (role_id)
        JOIN permission p USING (permission_id)
    ORDER BY rc.depth, p.permission_key;


--- (JOIN + custom filter) Filter and list members with privileges in channel 'general'
SELECT c.slug, au.username, r.role_name
    FROM channel c
    JOIN channel_member_role cmr USING (channel_id)
    JOIN app_user au USING (user_id)
    JOIN role r USING (role_id)
    WHERE c.slug = 'general' AND r.role_name IN ('moderator', 'admin', 'owner')
    ORDER BY
        CASE r.role_name    --- explicit sortering efter roll
            WHEN 'owner' THEN 1
            WHEN 'admin' THEN 2
            WHEN 'moderator' THEN 3
            ELSE 4
        END, au.username;

--- (JOIN + GROUP BY) List users with most channels joined, sorted by number of channels joined, including DM channels
SELECT au.username, COUNT(cm.channel_id) AS channels_joined
    FROM app_user au
    JOIN channel_member cm USING (user_id)
    GROUP BY au.username
    ORDER BY channels_joined DESC, au.username;
