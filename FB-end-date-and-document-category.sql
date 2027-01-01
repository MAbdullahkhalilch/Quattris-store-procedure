-- FB: the end date of a ticket and the category of a technician file.
-- Adds two empty columns. It does not change any existing data.
-- Until this is run, tickets and technician files load and save as before,
-- but the end date and the category are not remembered.

ALTER TABLE `tickets`
    ADD COLUMN `ticket_end_date` DATE NULL DEFAULT NULL AFTER `ticket_execution_date`;

ALTER TABLE `documents`
    ADD COLUMN `category` VARCHAR(50) NULL DEFAULT NULL;
