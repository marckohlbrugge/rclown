require "test_helper"

class ParameterFilteringTest < ActiveSupport::TestCase
  test "keeps notifier secrets out of the log" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    notifier = { "name" => "Ops", "webhook_url" => "https://hooks.slack.com/x", "url" => "https://example.com/x", "headers" => "Authorization: Bearer x" }

    assert_equal({ "name" => "Ops", "webhook_url" => "[FILTERED]", "url" => "[FILTERED]", "headers" => "[FILTERED]" }, filter.filter("notifier" => notifier)["notifier"])
  end
end
