class CreateCollaborationRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :collaboration_requests do |t|
      t.references :requester, null: false, foreign_key: { to_table: :users }, index: true
      t.references :article, null: false, foreign_key: true, index: true
      t.text :message
      t.string :status, null: false, default: 'pending'
      t.datetime :expires_at, null: false
      t.datetime :responded_at
      t.references :subforem, null: true, foreign_key: true, index: true

      t.timestamps
    end

    add_index :collaboration_requests, :status
    add_index :collaboration_requests, :expires_at
    add_index :collaboration_requests, [:requester_id, :article_id], unique: true, name: 'index_collaboration_requests_on_requester_and_article'
    add_index :collaboration_requests, [:article_id, :status]
    add_index :collaboration_requests, [:requester_id, :status]
  end
end
