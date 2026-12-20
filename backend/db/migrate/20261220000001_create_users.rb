class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :role, null: false
      t.timestamps
    end

    add_index :users, "LOWER(email)", unique: true, name: "index_users_on_lower_email"
    add_check_constraint :users, "role IN ('learner', 'mentor')", name: "users_valid_role"
    add_check_constraint :users, "btrim(name) <> '' AND btrim(email) <> ''", name: "users_required_identity"
  end
end
