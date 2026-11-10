DO $$
DECLARE
    tables_to_truncate text;
BEGIN
    SELECT string_agg(format('%I.%I', namespace.nspname, class.relname), ', '
                      ORDER BY namespace.nspname, class.relname)
    INTO tables_to_truncate
    FROM pg_class class
    JOIN pg_namespace namespace ON namespace.oid = class.relnamespace
    WHERE class.relkind IN ('r', 'p')
      AND namespace.nspname NOT IN ('public', 'pg_catalog', 'information_schema', 'hdb_catalog',
                                    'topology',
                                    'reusable_components', 'service_calendar', 'hsl_route')
      AND namespace.nspname !~ '^pg_toast'
      AND class.relname NOT IN ('flyway_schema_history', 'schema_version',
                                'vehicle_mode', 'vehicle_submode',
                                'external_source', 'direction', 'route_direction', 'type_of_line',
                                'day_type', 'journey_type', 'day_type', 'day_type_active_on_day_of_week',
                                'point_type',
                                'journey_type',
                                'transport_target', 'legacy_hsl_municipality_code',
                                'vehicle_type')
      AND NOT EXISTS (
          SELECT 1
          FROM pg_depend dependency
          WHERE dependency.classid = 'pg_class'::regclass
            AND dependency.objid = class.oid
            AND dependency.deptype = 'e'
      );

    IF tables_to_truncate IS NOT NULL THEN
        RAISE NOTICE 'Truncating tables: %', tables_to_truncate;
        EXECUTE 'TRUNCATE TABLE ' || tables_to_truncate;
    END IF;
END
$$;
