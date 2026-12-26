class Rclone::SizeChecker
  attr_reader :config_file, :rclone_path, :excludes

  TIMEOUT = 30.minutes

  def initialize(config_file, rclone_path:, excludes: [])
    @config_file = config_file
    @rclone_path = rclone_path
    @excludes = Array(excludes)
  end

  def check
    stdout, stderr, status = Rclone::TimeLimit.capture3(*build_command, timeout: TIMEOUT)

    unless status.success?
      Rails.logger.warn "[SizeChecker] Error checking size: #{stderr}"
      return nil
    end

    parse_json(stdout)
  rescue Timeout::Error, JSON::ParserError => e
    Rails.logger.warn "[SizeChecker] Error checking size: #{e.message}"
    nil
  end

  private
    def build_command
      cmd = [
        "rclone", "size",
        rclone_path,
        "--json",
        "--config", config_file.path
      ]

      excludes.each do |pattern|
        cmd += [ "--exclude", pattern ]
      end

      cmd
    end

    def parse_json(output)
      data = JSON.parse(output)
      { count: data["count"], bytes: data["bytes"] }
    end
end
