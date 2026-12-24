-- WD-12: store the clock-in and clock-out dates, so overnight work can be calculated.
-- Adds two empty columns to tickets. It does not change any existing data.
-- Run this file only once.

ALTER TABLE `tickets`
    ADD COLUMN `fe_date_in` DATE NULL DEFAULT NULL AFTER `fe_time_in`,
    ADD COLUMN `fe_date_out` DATE NULL DEFAULT NULL AFTER `fe_time_out`;
