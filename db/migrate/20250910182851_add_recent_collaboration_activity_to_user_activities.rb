class AddRecentCollaborationActivityToUserActivities < ActiveRecord::Migration[7.0]
  def change
    add_column :user_activities, :recent_collaboration_activity, :text, default: "[]"
  end
end
