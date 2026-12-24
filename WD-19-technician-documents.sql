-- WD-19: store the files of a technician in the existing documents table.
-- Adds two empty columns to documents. It does not change any existing data.
-- Run this file only once.

ALTER TABLE `documents`
    ADD COLUMN `content` LONGTEXT NULL DEFAULT NULL,
    ADD COLUMN `uploaded_by` BIGINT UNSIGNED NULL DEFAULT NULL;
