-- NEX.dev LifeSim - schema v1
-- Applied automatically by server/db/migrations.lua. Do not run by hand.

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_profiles` (
    `character_id`   VARCHAR(64)  NOT NULL,
    `identifier`     VARCHAR(64)  NOT NULL,
    `display_name`   VARCHAR(64)  NOT NULL,
    `created_at`     DATETIME     NOT NULL,
    `last_seen_at`   DATETIME     NOT NULL,
    `drives`         LONGTEXT     NOT NULL,
    `reputation`     LONGTEXT     NOT NULL,
    `flags`          LONGTEXT     NOT NULL,
    `schema_version` SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    PRIMARY KEY (`character_id`),
    KEY `idx_identifier` (`identifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_schedule_rules` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id` VARCHAR(64) NOT NULL,
    `category`     VARCHAR(32) NOT NULL,
    `title`        VARCHAR(96) NOT NULL,
    `days_mask`    TINYINT UNSIGNED NOT NULL,
    `start_minute` SMALLINT UNSIGNED NOT NULL,
    `duration_min` SMALLINT UNSIGNED NOT NULL,
    `anchor_id`    VARCHAR(64) NULL,
    `active`       TINYINT(1) NOT NULL DEFAULT 1,
    `meta`         LONGTEXT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_char_active` (`character_id`, `active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_schedule_occurrences` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id` VARCHAR(64) NOT NULL,
    `rule_id`      BIGINT UNSIGNED NULL,
    `category`     VARCHAR(32) NOT NULL,
    `title`        VARCHAR(96) NOT NULL,
    `anchor_id`    VARCHAR(64) NULL,
    `starts_at`    DATETIME NOT NULL,
    `ends_at`      DATETIME NOT NULL,
    `status`       VARCHAR(16) NOT NULL,
    `resolved_at`  DATETIME NULL,
    `meta`         LONGTEXT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_rule_slot` (`character_id`, `rule_id`, `starts_at`),
    KEY `idx_char_window` (`character_id`, `starts_at`),
    KEY `idx_char_status` (`character_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_events` (
    `id`             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id`   VARCHAR(64) NOT NULL,
    `template_id`    VARCHAR(64) NOT NULL,
    `chain_id`       VARCHAR(64) NULL,
    `stage`          SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    `status`         VARCHAR(16) NOT NULL,
    `created_at`     DATETIME NOT NULL,
    `expires_at`     DATETIME NULL,
    `resolved_at`    DATETIME NULL,
    `choice_id`      VARCHAR(64) NULL,
    `reward_claimed` TINYINT(1) NOT NULL DEFAULT 0,
    `actors`         LONGTEXT NULL,
    `state`          LONGTEXT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_char_status` (`character_id`, `status`),
    KEY `idx_expiry` (`status`, `expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_template_seen` (
    `character_id` VARCHAR(64) NOT NULL,
    `template_id`  VARCHAR(64) NOT NULL,
    `seen_count`   INT UNSIGNED NOT NULL DEFAULT 0,
    `last_seen_at` DATETIME NOT NULL,
    PRIMARY KEY (`character_id`, `template_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_relationships` (
    `id`                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id`        VARCHAR(64) NOT NULL,
    `target_type`         VARCHAR(16) NOT NULL,
    `target_id`           VARCHAR(64) NOT NULL,
    `trust`               SMALLINT NOT NULL DEFAULT 0,
    `familiarity`         SMALLINT NOT NULL DEFAULT 0,
    `affinity`            SMALLINT NOT NULL DEFAULT 0,
    `tension`             SMALLINT NOT NULL DEFAULT 0,
    `first_met_at`        DATETIME NOT NULL,
    `last_interaction_at` DATETIME NOT NULL,
    `meta`                LONGTEXT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_relationship` (`character_id`, `target_type`, `target_id`),
    KEY `idx_char` (`character_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_relationship_events` (
    `id`              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `relationship_id` BIGINT UNSIGNED NOT NULL,
    `kind`            VARCHAR(32) NOT NULL,
    `weight`          SMALLINT NOT NULL,
    `source_type`     VARCHAR(16) NULL,
    `source_id`       BIGINT UNSIGNED NULL,
    `created_at`      DATETIME NOT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_rel_time` (`relationship_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_history` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id` VARCHAR(64) NOT NULL,
    `kind`         VARCHAR(32) NOT NULL,
    `title`        VARCHAR(120) NOT NULL,
    `body`         VARCHAR(255) NULL,
    `occurred_at`  DATETIME NOT NULL,
    `meta`         LONGTEXT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_char_time` (`character_id`, `occurred_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_notifications` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id` VARCHAR(64) NOT NULL,
    `kind`         VARCHAR(32) NOT NULL,
    `title`        VARCHAR(120) NOT NULL,
    `body`         VARCHAR(255) NULL,
    `event_id`     BIGINT UNSIGNED NULL,
    `created_at`   DATETIME NOT NULL,
    `read_at`      DATETIME NULL,
    PRIMARY KEY (`id`),
    KEY `idx_char_unread` (`character_id`, `read_at`),
    KEY `idx_char_time` (`character_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nexdev_lifesim_money_log` (
    `id`           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `character_id` VARCHAR(64) NOT NULL,
    `account`      VARCHAR(16) NOT NULL,
    `amount`       INT NOT NULL,
    `reason`       VARCHAR(96) NOT NULL,
    `event_id`     BIGINT UNSIGNED NULL,
    `created_at`   DATETIME NOT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_char_time` (`character_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
