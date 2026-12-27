-- BUG-02: delete only the requested ticket.
-- The old DeleteTicket procedure used one id for both the ticket and the notification,
-- so approving a request could also delete the ticket whose number equals the notification id.
-- This adds two procedures, one for each case. It does not change any existing data.
--   DeleteTicketDirect    called from the ticket form, with a ticket id
--   AnswerTicketDeletion  called from the bell, with a notification id and the ticket it names
-- Until this is run, deleting, approving and rejecting show an error and change nothing.
-- The old DeleteTicket procedure is no longer called. It is left in place so that the
-- previous version of the app keeps working until the new one is deployed.
-- Drop it after that: DROP PROCEDURE IF EXISTS `DeleteTicket`;

DROP PROCEDURE IF EXISTS `DeleteTicketDirect`;
DROP PROCEDURE IF EXISTS `AnswerTicketDeletion`;

DELIMITER //

-- A user without a team lead deletes the ticket. For any other user a request is sent
-- to the team lead, and the ticket is only marked as waiting for the answer.
CREATE PROCEDURE `DeleteTicketDirect`(
	IN `p_user_id` INT,
	IN `p_ticket_id` INT,
	IN `p_deleted_at` DATETIME
)
BEGIN
    DECLARE v_user_id BIGINT DEFAULT NULL;
    DECLARE v_team_lead_id BIGINT DEFAULT NULL;
    DECLARE v_user_name VARCHAR(250) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT u.id, u.team_lead_id, CONCAT(u.first_name, ' ', u.last_name)
    INTO v_user_id, v_team_lead_id, v_user_name
    FROM users u
    WHERE u.id = p_user_id;

    IF v_user_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown user';
    END IF;

    START TRANSACTION;

    IF v_team_lead_id IS NULL THEN
        UPDATE tickets t
        SET t.ticket_deletion_status = '2',
            t.deleted_at = p_deleted_at
        WHERE t.id = p_ticket_id
          AND t.ticket_deletion_status IN ('0', '1');
    ELSE
        UPDATE tickets t
        SET t.ticket_deletion_status = '1'
        WHERE t.id = p_ticket_id
          AND t.ticket_deletion_status = '0';

        INSERT INTO notifications
            (userid, action, module, date, time, isread, isclear, message, type, deletion_requested_by)
        VALUES
            (v_team_lead_id, 'delete', 'Ticket', NOW(), NOW(), 0, 0,
             CONCAT(v_user_name, ' has requested to delete the Ticket ', p_ticket_id), 'action_required', p_user_id);
    END IF;

    COMMIT;
END//

-- The team lead approves (1) or rejects (0) a request. Nothing happens unless the
-- notification is an open request to this user and names exactly this ticket.
CREATE PROCEDURE `AnswerTicketDeletion`(
	IN `p_user_id` INT,
	IN `p_notification_id` BIGINT,
	IN `p_ticket_id` INT,
	IN `p_deleted_at` DATETIME,
	IN `p_approved` INT
)
BEGIN
    DECLARE v_notification_id BIGINT DEFAULT NULL;
    DECLARE v_requested_by BIGINT DEFAULT NULL;
    DECLARE v_team_lead_name VARCHAR(250) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT n.id, n.deletion_requested_by
    INTO v_notification_id, v_requested_by
    FROM notifications n
    WHERE n.id = p_notification_id
      AND n.userid = p_user_id
      AND n.type = 'action_required'
      AND COALESCE(n.isclear, 0) = 0
      AND n.message LIKE CONCAT('% has requested to delete the Ticket ', p_ticket_id)
    FOR UPDATE;

    IF v_notification_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No open delete request for this ticket';
    END IF;

    SELECT CONCAT(u.first_name, ' ', u.last_name)
    INTO v_team_lead_name
    FROM users u
    WHERE u.id = p_user_id;

    IF p_approved = 1 THEN
        UPDATE tickets t
        SET t.ticket_deletion_status = '2',
            t.deleted_at = p_deleted_at
        WHERE t.id = p_ticket_id
          AND t.ticket_deletion_status IN ('0', '1');
    ELSE
        UPDATE tickets t
        SET t.ticket_deletion_status = '0'
        WHERE t.id = p_ticket_id
          AND t.ticket_deletion_status = '1';
    END IF;

    UPDATE notifications n
    SET n.isread = 1,
        n.isclear = 1
    WHERE n.id = v_notification_id;

    IF v_requested_by IS NOT NULL THEN
        INSERT INTO notifications
            (userid, action, module, date, time, isread, isclear, message, type)
        VALUES
            (v_requested_by, 'delete', 'Ticket', NOW(), NOW(), 0, 0,
             CONCAT(v_team_lead_name,
                    IF(p_approved = 1, ' has approved to delete the Ticket ', ' has rejected to delete the Ticket '),
                    p_ticket_id), 'info');
    END IF;

    COMMIT;
END//

DELIMITER ;
