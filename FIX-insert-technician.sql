-- Fix: saving a new technician fails with "Illegal mix of collations".
-- The procedure searched for the new technician by guid, and that comparison failed
-- after the technician was already saved. It now uses the new id directly.
-- It also saves everything or nothing, so a failed save leaves no half-saved technician.
-- This replaces only the procedure insert_technician. It does not change any data.

DROP PROCEDURE IF EXISTS `insert_technician`;

DELIMITER //
CREATE PROCEDURE `insert_technician`(
	IN `p_first_name` VARCHAR(255),
	IN `p_last_name` VARCHAR(255),
	IN `p_disability` BOOLEAN,
	IN `p_email` VARCHAR(255),
	IN `p_skype` VARCHAR(255),
	IN `p_profile_link` TEXT,
	IN `p_whats_app` VARCHAR(255),
	IN `p_phone` VARCHAR(255),
	IN `p_country_id` INT,
	IN `p_city_id` INT,
	IN `p_address` TEXT,
	IN `p_near_by_areas` TEXT,
	IN `p_work_permit` TEXT,
	IN `p_field_engineer_type` VARCHAR(50),
	IN `p_recruiter_id` INT,
	IN `p_title` VARCHAR(255),
	IN `p_employment_status_id` INT,
	IN `p_availability` VARCHAR(255),
	IN `p_currency_id` INT,
	IN `p_currency_rate` VARCHAR(255),
	IN `p_selected_skills` JSON,
	IN `p_selected_skillsets` JSON,
	IN `p_selected_certificates` JSON,
	IN `p_selected_toolkits` JSON,
	IN `p_selected_languages` JSON,
	IN `p_feedback` TEXT,
	IN `p_is_skills_for_reporting` INT,
	IN `p_is_skillset_for_reporting` INT,
	IN `p_is_certificates_for_reporting` INT,
	IN `p_is_toolkits_for_reporting` INT,
	IN `p_is_languages_for_reporting` INT,
	IN `p_latitude` DECIMAL(10, 8),
	IN `p_longitude` DECIMAL(11, 8),
	IN `p_created_by` INT
)
BEGIN
    DECLARE technician_id BIGINT UNSIGNED;
    DECLARE technician_guid CHAR(36);

    -- If any step fails, save nothing and send the error to the app
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET technician_guid = UUID();

    START TRANSACTION;

    -- Insert Technician Data
    INSERT INTO technicians (
        first_name, last_name, disability, email, skype, profile_link, whats_app, phone, 
        country_id, city_id, address, near_by_areas, work_permit, field_engineer_type, 
        recruiter_id, title, employment_status_id, availability, currency_rate, rate, 
        is_skills_for_reporting, is_skillsets_for_reporting, is_certificates_for_reporting, 
        is_toolkits_for_reporting, is_languages_for_reporting, latitude, longitude, feedback, 
        created_by, guid
    ) VALUES (
        p_first_name, p_last_name, p_disability, p_email, 
        NULLIF(p_skype, ''), NULLIF(p_profile_link, ''), p_whats_app, p_phone,  
        p_country_id, p_city_id, NULLIF(p_address, ''), NULLIF(p_near_by_areas, ''), 
        NULLIF(p_work_permit, ''), p_field_engineer_type, NULLIF(p_recruiter_id, 0), 
        p_title, p_employment_status_id, p_availability, p_currency_id, 
        NULLIF(p_currency_rate, ''), p_is_skills_for_reporting, 
        p_is_skillset_for_reporting, p_is_certificates_for_reporting, 
        p_is_toolkits_for_reporting, p_is_languages_for_reporting, 
        p_latitude, p_longitude, p_feedback, p_created_by, technician_guid
    );

    -- The id of the technician that was just added
    SET technician_id = LAST_INSERT_ID();

    -- Insert selected skills
    IF COALESCE(JSON_LENGTH(p_selected_skills), 0) > 0 THEN
        INSERT INTO technician_skills (technician_id, skill_id, skill_level)
        SELECT technician_id, 
               Skill_ID, 
               Skill_Value
        FROM JSON_TABLE(
            p_selected_skills,
            "$[*]" COLUMNS (
                Skill_ID INT PATH "$.id",
                Skill_Value VARCHAR(255) PATH "$.level"
            )
        ) AS skill;
    END IF;

    -- Insert selected languages
    IF COALESCE(JSON_LENGTH(p_selected_languages), 0) > 0 THEN
        INSERT INTO technician_languages (technician_id, language_id, language_level)
        SELECT technician_id, 
               Language_ID, 
               Language_Level
        FROM JSON_TABLE(
            p_selected_languages, 
            "$[*]" COLUMNS (
                Language_ID INT PATH "$.id", 
                Language_Level VARCHAR(255) PATH "$.level"
            )
        ) AS language;
    END IF;

    -- Insert selected skillsets
    IF COALESCE(JSON_LENGTH(p_selected_skillsets), 0) > 0 THEN
        INSERT INTO technician_skillsets (technician_id, skillset_id)
        SELECT technician_id, 
               Skillset_ID
        FROM JSON_TABLE(
            p_selected_skillsets,
            "$[*]" COLUMNS (
                Skillset_ID INT PATH "$.id"
            )
        ) AS skillset;
    END IF;

    -- Insert selected toolkits
    IF COALESCE(JSON_LENGTH(p_selected_toolkits), 0) > 0 THEN
        INSERT INTO technician_toolkits (technician_id, toolkit_id)
        SELECT technician_id, 
               Toolkit_ID
        FROM JSON_TABLE(
            p_selected_toolkits,
            "$[*]" COLUMNS (
                Toolkit_ID INT PATH "$.id"
            )
        ) AS toolkit;
    END IF;

    -- Insert selected certificates
    IF COALESCE(JSON_LENGTH(p_selected_certificates), 0) > 0 THEN
        INSERT INTO technician_certificates (technician_id, certificate_id)
        SELECT technician_id, 
               Certificate_ID
        FROM JSON_TABLE(
            p_selected_certificates,
            "$[*]" COLUMNS (
                Certificate_ID INT PATH "$.id",
                Certificate_Type INT PATH "$.type"
            )
        ) AS certificate;
    END IF;

    COMMIT;

END//
DELIMITER ;
