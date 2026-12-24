require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  # format_bytes tests
  test "format_bytes returns dash for nil" do
    assert_equal "—", format_bytes(nil)
  end

  test "format_bytes formats terabytes" do
    assert_equal "2.05 TB", format_bytes(2_050_000_000_000)
  end

  test "format_bytes formats gigabytes" do
    assert_equal "1.50 GB", format_bytes(1_500_000_000)
  end

  test "format_bytes formats megabytes" do
    assert_equal "1.50 MB", format_bytes(1_500_000)
  end

  test "format_bytes formats kilobytes" do
    assert_equal "1.50 KB", format_bytes(1_500)
  end

  test "format_bytes formats bytes" do
    assert_equal "500 B", format_bytes(500)
  end

  # format_duration tests
  test "format_duration returns dash for nil" do
    assert_equal "—", format_duration(nil)
  end

  test "format_duration formats hours and minutes" do
    assert_equal "2h 30m", format_duration(9000)
  end

  test "format_duration formats minutes and seconds" do
    assert_equal "5m 30s", format_duration(330)
  end

  test "format_duration formats seconds only" do
    assert_equal "45s", format_duration(45)
  end

  test "short_distance picks one unit" do
    assert_equal "45s", short_distance(45)
    assert_equal "18h", short_distance(18.hours + 20.minutes)
    assert_equal "6d", short_distance(6.days + 3.hours)
    assert_equal "3mo", short_distance(100.days)
  end

  test "status_mark gives a status a shape and a label" do
    assert_select Nokogiri::HTML.fragment(status_mark("failed")), "span", text: "Failed" do
      assert_select "svg[aria-hidden=true]"
    end
  end
end
