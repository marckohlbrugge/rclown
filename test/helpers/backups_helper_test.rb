require "test_helper"

class BackupsHelperTest < ActionView::TestCase
  include ApplicationHelper

  test "the headline leads with failures" do
    assert_equal "2 backups failed their last run", backups_headline(%w[failed running success failed])
    assert_equal "1 backup failed its last run", backups_headline(%w[failed success])
  end

  test "a path may wrap after each slash" do
    assert_dom_equal "/<wbr>r2/<wbr>betalist-production", breakable_path("r2/betalist-production")
    assert_dom_equal "/<wbr>&lt;b&gt;", breakable_path("<b>")
  end

  test "the headline says what is running when nothing failed" do
    assert_equal "1 backup running", backups_headline(%w[running success disabled])
  end

  test "the headline counts the healthy ones, and leaves disabled backups out" do
    assert_equal "All 2 backups succeeded on their last run", backups_headline(%w[success success disabled])
    assert_equal "2 of 3 backups succeeded on their last run", backups_headline(%w[success success pending])
    assert_equal "Your backup succeeded on its last run", backups_headline(%w[success])
  end

  test "the headline for backups that have nothing to show yet" do
    assert_equal "Waiting for the first run", backups_headline(%w[pending])
    assert_equal "All backups are disabled", backups_headline(%w[disabled disabled])
  end

  test "a day with one success counts as backed up" do
    runs = [ BackupRun.new(status: :failed), BackupRun.new(status: :success) ]

    assert_equal "success", day_status(runs)
    assert_nil day_status([])
  end

  test "a day's title names its runs" do
    runs = [ BackupRun.new(status: :failed), BackupRun.new(status: :failed), BackupRun.new(status: :success) ]

    assert_equal "Thu, Jan 1: 2 failed and success", day_title(Date.new(2026, 1, 1), runs)
    assert_equal "Thu, Jan 1: no run", day_title(Date.new(2026, 1, 1), [])
  end

  test "next_run of a backup whose time has passed is due now" do
    backup = backups(:daily_backup)

    backup.last_run_at = 3.days.ago
    assert_equal "Due now", next_run(backup)

    backup.last_run_at = 1.hour.ago
    assert_match "in 22h", next_run(backup)
  end

  test "highlighted_log sets errors apart and escapes the rest" do
    log = "INFO  : <b>.jpg: Copied\n2026/01/01 ERROR : a.jpg: Failed to copy\nFailed to sync: 1 error\nINFO  : done\n"

    html = highlighted_log(log)

    assert_includes html, "&lt;b&gt;.jpg"
    assert_includes html, %(<span class="text-failed">2026/01/01 ERROR : a.jpg: Failed to copy\nFailed to sync: 1 error\n</span>)
    assert html.end_with?("INFO  : done\n")
  end
end
