require "test_helper"

class Notifiers::TestsControllerTest < ActionDispatch::IntegrationTest
  setup { @notifier = notifiers(:webhook_notifier) }

  test "a test that arrives says so, and can be sent again" do
    stub_request(:post, @notifier.url).to_return(status: 200)

    post notifier_test_url(@notifier), as: :turbo_stream

    assert_turbo_stream action: :replace, target: dom_id(@notifier, :test) do
      assert_select "template div##{dom_id(@notifier, :test)}" do
        assert_select "[role=status]", "Test sent."
        assert_select "form[action=?] button", notifier_test_path(@notifier), "Send another"
      end
    end
  end

  test "a test that fails says why, and can be sent again" do
    stub_request(:post, @notifier.url).to_timeout

    post notifier_test_url(@notifier), as: :turbo_stream

    assert_turbo_stream action: :replace, target: dom_id(@notifier, :test) do
      assert_select "template div##{dom_id(@notifier, :test)}" do
        assert_select "[role=alert]", /The test failed/
        assert_select "button", "Send another"
      end
    end
  end
end
