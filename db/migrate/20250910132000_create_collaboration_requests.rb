class CreateCollaborationRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :collaboration_requests do |t|
      t.references :article, null: false, foreign_key: true
      t.bigint :requester_id, null: false
      t.bigint :recipient_id, null: false
      t.integer :status, null: false, default: 0
      t.text :message
      t.datetime :expires_at
      t.timestamps
    end

    add_index :collaboration_requests, :requester_id
    add_index :collaboration_requests, :recipient_id
    add_foreign_key :collaboration_requests, :users, column: :requester_id
    add_foreign_key :collaboration_requests, :users, column: :recipient_id
    add_index :collaboration_requests, [:article_id, :requester_id, :recipient_id, :status], name: "idx_collab_req_uniqueness", unique: true, where: "status = 0" # pending only
  end
end

