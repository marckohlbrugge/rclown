require "test_helper"

class BackupsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @backup = backups(:daily_backup)
    @source_storage = storages(:source_bucket)
    @destination_storage = storages(:destination_only_storage)
  end

  test "the overview is the home page and leads with what needs attention" do
    @backup.runs.running.update_all(status: "failed", finished_at: 1.minute.ago)

    get root_url

    assert_response :success
    assert_select "h1", "1 backup failed its last run"
    assert_select "li##{dom_id(@backup)} a[href=?]", backup_path(@backup)
  end

  test "the overview gives every backup its last 30 days" do
    get backups_url

    assert_select "li##{dom_id(@backup)} [role=img][aria-label^='Last 30 days']" do
      assert_select ".tick", 30
    end
  end

  test "the overview without backups says how to start" do
    BackupRun.delete_all
    Backup.delete_all

    get root_url

    assert_select "h1", "No backups yet"
    assert_select "a[href=?]", new_backup_path
  end

  test "show lists the runs and what the backup does" do
    get backup_url(@backup)

    assert_response :success
    assert_select "ul##{dom_id(@backup, :runs)} li", minimum: 4
    assert_select "dt", "Schedule"
  end

  test "a backup that never ran is due now, not due in the past" do
    backup = backups(:weekly_backup)
    backup.update_columns(created_at: 2.months.ago, last_run_at: nil)

    get backup_url(backup)

    assert_select "dd", "Due now"
  end

  test "new and edit render the form" do
    get new_backup_url
    assert_select "form select[name='backup[source_storage_id]']"

    get edit_backup_url(@backup)
    assert_select "form input[name='backup[schedule]'][checked]"
  end

  test "a backup that can't be saved says why" do
    post backups_url, params: { backup: { source_storage_id: @source_storage.id, destination_storage_id: @source_storage.id } }

    assert_response :unprocessable_entity
    assert_select "[role=alert] li", "Destination storage must be different from source"
  end

  test "a backup into another backup's folder can't be saved" do
    assert_no_difference("Backup.count") do
      post backups_url, params: { backup: { source_storage_id: storages(:source_only_storage).id, destination_storage_id: storages(:destination_bucket).id, schedule: "daily" } }
    end

    assert_select "[role=alert] li", /overlaps with "Daily R2 to B2"/
  end

  test "should create backup with paths" do
    assert_difference("Backup.count") do
      post backups_url, params: {
        backup: {
          source_storage_id: @source_storage.id,
          destination_storage_id: @destination_storage.id,
          source_path: "data/exports",
          destination_path: "backups/daily",
          schedule: "daily",
          enabled: true
        }
      }
    end

    backup = Backup.last
    assert_equal "data/exports", backup.source_path
    assert_equal "backups/daily", backup.destination_path
    assert_redirected_to backup_url(backup)
  end

  test "should update backup with paths" do
    patch backup_url(@backup), params: {
      backup: {
        source_path: "new/source/path",
        destination_path: "new/dest/path"
      }
    }

    @backup.reload
    assert_equal "new/source/path", @backup.source_path
    assert_equal "new/dest/path", @backup.destination_path
    assert_redirected_to backup_url(@backup)
  end

  test "should clear paths when set to empty" do
    @backup.update!(source_path: "existing/path", destination_path: "other/path")

    patch backup_url(@backup), params: {
      backup: {
        source_path: "",
        destination_path: ""
      }
    }

    @backup.reload
    assert_equal "", @backup.source_path
    assert_equal "", @backup.destination_path
  end
end
