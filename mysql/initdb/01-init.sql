-- =============================================================================
-- 文件：01-init.sql
-- 存放路径：mysql/initdb/01-init.sql
--
-- 作用：MySQL 首次启动（数据目录为空）时自动执行的初始化脚本。
--       docker-compose.yml 把本目录挂载到容器的 /docker-entrypoint-initdb.d/，
--       官方镜像会在首次启动时按文件名顺序执行其中的 SQL 文件。
--       执行顺序：先建库 → 再切换到该库 → 最后建表。
--       这里只演示通用写法，不包含任何业务表或业务数据。
-- 执行时机：仅第一次初始化数据目录时执行一次；之后修改本文件不会自动重新执行，
--           若需重新执行，必须删除数据卷（docker compose down -v）后重建。
-- =============================================================================

-- ---------- 第 1 步：建库 ----------
-- IF NOT EXISTS：库已存在时跳过，避免与官方镜像自动创建的同名库冲突
-- utf8mb4：字符集，支持中文及 emoji
CREATE DATABASE IF NOT EXISTS demo_db
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_general_ci;

-- ---------- 第 2 步：切换数据库 ----------
-- 后面的建表语句都创建在 demo_db 中
USE demo_db;

-- ---------- 第 3 步：建表 ----------
-- IF NOT EXISTS：表已存在时跳过
CREATE TABLE IF NOT EXISTS t_demo (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '主键',
    name        VARCHAR(64)     NOT NULL DEFAULT ''     COMMENT '名称',
    create_time DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '教学演示表';
