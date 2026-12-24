require "test_helper"

class Backups::RunsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @run = backup_runs(:failed_run)
    @run.append_log("2026/01/01 03:00:00 INFO  : file.jpg: Copied (new)\n2026/01/01 03:00:01 ERROR : file2.jpg: Failed to copy\n")
  end

  teardown { @run.clear_log }

  test "show sets the log's errors apart" do
    get backup_run_url(@run.backup, @run)

    assert_response :success
    assert_select "pre span.text-failed", /ERROR : file2.jpg/
    assert_select "pre span.text-failed", text: /Copied/, count: 0
  end

  test "show without a log says so" do
    run = backup_runs(:successful_run)

    get backup_run_url(run.backup, run)

    assert_select "pre", count: 0
    assert_select "p", "This run left no log."
  end
end
