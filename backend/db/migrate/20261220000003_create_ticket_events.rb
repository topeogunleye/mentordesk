class CreateTicketEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :ticket_events do |t|
      t.references :ticket, null: false, foreign_key: true
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :event_type, null: false
      t.jsonb :details, null: false, default: {}
      t.timestamps
    end

    add_index :ticket_events, [ :ticket_id, :created_at, :id ]
    add_check_constraint :ticket_events, "event_type IN ('created', 'claimed', 'resolved', 'reopened')",
      name: "ticket_events_valid_type"
    add_check_constraint :ticket_events, "jsonb_typeof(details) = 'object'",
      name: "ticket_events_details_object"
  end
end
