# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_20_000004) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "authentication_sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_authentication_sessions_on_expires_at"
    t.index ["token_digest"], name: "index_authentication_sessions_on_token_digest", unique: true
    t.index ["user_id"], name: "index_authentication_sessions_on_user_id"
  end

  create_table "ticket_events", force: :cascade do |t|
    t.bigint "ticket_id", null: false
    t.bigint "actor_id", null: false
    t.string "event_type", null: false
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_ticket_events_on_actor_id"
    t.index ["ticket_id", "created_at", "id"], name: "index_ticket_events_on_ticket_id_and_created_at_and_id"
    t.index ["ticket_id"], name: "index_ticket_events_on_ticket_id"
    t.check_constraint "event_type::text = ANY (ARRAY['created'::character varying::text, 'claimed'::character varying::text, 'resolved'::character varying::text, 'reopened'::character varying::text])", name: "ticket_events_valid_type"
    t.check_constraint "jsonb_typeof(details) = 'object'::text", name: "ticket_events_details_object"
  end

  create_table "tickets", force: :cascade do |t|
    t.bigint "learner_id", null: false
    t.bigint "mentor_id"
    t.string "title", null: false
    t.text "description", null: false
    t.text "expected_behavior", null: false
    t.text "actual_behavior", null: false
    t.text "reproduction_steps", null: false
    t.string "category", null: false
    t.string "priority", default: "normal", null: false
    t.string "status", default: "open", null: false
    t.text "resolution"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category", "priority"], name: "index_tickets_on_category_and_priority"
    t.index ["learner_id"], name: "index_tickets_on_learner_id"
    t.index ["mentor_id"], name: "index_tickets_on_mentor_id"
    t.index ["status", "created_at"], name: "index_tickets_on_status_and_created_at"
    t.check_constraint "mentor_id IS NULL OR learner_id <> mentor_id", name: "tickets_distinct_participants"
    t.check_constraint "priority::text = ANY (ARRAY['low'::character varying::text, 'normal'::character varying::text, 'high'::character varying::text, 'urgent'::character varying::text])", name: "tickets_valid_priority"
    t.check_constraint "status::text = 'open'::text AND mentor_id IS NULL AND resolution IS NULL OR status::text = 'in_progress'::text AND mentor_id IS NOT NULL AND resolution IS NULL OR status::text = 'resolved'::text AND mentor_id IS NOT NULL AND resolution IS NOT NULL AND btrim(resolution) <> ''::text", name: "tickets_valid_lifecycle"
    t.check_constraint "status::text = ANY (ARRAY['open'::character varying::text, 'in_progress'::character varying::text, 'resolved'::character varying::text])", name: "tickets_valid_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
    t.check_constraint "btrim(name::text) <> ''::text AND btrim(email::text) <> ''::text", name: "users_required_identity"
    t.check_constraint "role::text = ANY (ARRAY['learner'::character varying::text, 'mentor'::character varying::text])", name: "users_valid_role"
  end

  add_foreign_key "authentication_sessions", "users"
  add_foreign_key "ticket_events", "tickets"
  add_foreign_key "ticket_events", "users", column: "actor_id"
  add_foreign_key "tickets", "users", column: "learner_id"
  add_foreign_key "tickets", "users", column: "mentor_id"
end
