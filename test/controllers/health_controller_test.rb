require "test_helper"

class HealthControllerTest < ActionDispatch::IntegrationTest
  test "show lists what is running" do
    get health_url

    assert_response :success
    assert_select "h1", "Health"
    assert_select "a[href=?]", backup_run_path(backups(:daily_backup), backup_runs(:running_run))
  end
end
