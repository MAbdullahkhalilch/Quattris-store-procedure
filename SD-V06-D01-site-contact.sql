-- SD-V06-D01: store the phone and email of the contact person at each project site.
-- Adds two empty columns to project_sites. It does not change any existing data.
-- Run this file only once.

ALTER TABLE `project_sites`
    ADD COLUMN `poc_phone` VARCHAR(50) NULL DEFAULT NULL AFTER `poc_name`,
    ADD COLUMN `poc_email` VARCHAR(255) NULL DEFAULT NULL AFTER `poc_phone`;
