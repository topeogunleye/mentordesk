class CreateTickets < ActiveRecord::Migration[8.1]
  def change
    create_table :tickets do |t|
      t.references :learner, null: false, foreign_key: { to_table: :users }
      t.references :mentor, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :description, null: false
      t.text :expected_behavior, null: false
      t.text :actual_behavior, null: false
      t.text :reproduction_steps, null: false
      t.string :category, null: false
      t.string :priority, null: false, default: "normal"
      t.string :status, null: false, default: "open"
      t.text :resolution
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end

    add_index :tickets, [ :status, :created_at ]
    add_index :tickets, [ :category, :priority ]
    add_check_constraint :tickets, "priority IN ('low', 'normal', 'high', 'urgent')",
      name: "tickets_valid_priority"
    add_check_constraint :tickets, "status IN ('open', 'in_progress', 'resolved')",
      name: "tickets_valid_status"
    add_check_constraint :tickets, <<~SQL.squish, name: "tickets_valid_lifecycle"
      (status = 'open' AND mentor_id IS NULL AND resolution IS NULL)
      OR (status = 'in_progress' AND mentor_id IS NOT NULL AND resolution IS NULL)
      OR (status = 'resolved' AND mentor_id IS NOT NULL AND resolution IS NOT NULL AND btrim(resolution) <> '')
    SQL
    add_check_constraint :tickets, "mentor_id IS NULL OR learner_id <> mentor_id",
      name: "tickets_distinct_participants"
  end
end
