class CreateAuthenticationSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :authentication_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :authentication_sessions, :token_digest, unique: true
    add_index :authentication_sessions, :expires_at
  end
end
