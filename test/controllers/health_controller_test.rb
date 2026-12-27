require "test_helper"

class HealthControllerTest < ActionDispatch::IntegrationTest
  test "show lists what is running" do
    get health_url

    assert_response :success
    assert_select "h1", "Health"
    assert_select "a[href=?]", backup_run_path(backups(:daily_backup), backup_runs(:running_run))
  end

  test "show tells failed jobs apart from waiting ones" do
    SolidQueue::ReadyExecution.stub(:count, 2) do
      SolidQueue::ScheduledExecution.stub(:count, 1) do
        SolidQueue::ClaimedExecution.stub(:count, 0) do
          SolidQueue::FailedExecution.stub(:count, 4) { get health_url }
        end
      end
    end

    assert_select "dt", "Jobs pending" do |terms|
      assert_equal "2", terms.first.next_element.text
    end
    assert_select "dt", "Jobs failed" do |terms|
      assert_equal "4", terms.first.next_element.text
    end
  end

  test "show leaves failed jobs out when there are none" do
    get health_url

    assert_select "dt", text: "Jobs failed", count: 0
  end
end
