class Provider < ApplicationRecord
  include RcloneConfigurable, BucketDiscoverable

  PROVIDER_TYPES = {
    cloudflare_r2: "Cloudflare R2",
    backblaze_b2: "Backblaze B2",
    amazon_s3: "Amazon S3",
    s3_compatible: "S3 Compatible"
  }.freeze

  enum :provider_type, {
    cloudflare_r2: "cloudflare_r2",
    backblaze_b2: "backblaze_b2",
    amazon_s3: "amazon_s3",
    s3_compatible: "s3_compatible"
  }

  encrypts :access_key_id
  encrypts :secret_access_key

  has_many :storages, dependent: :destroy

  validates :name, presence: true
  validates :provider_type, presence: true
  validates :access_key_id, presence: true
  validates :secret_access_key, presence: true
  # Each of these becomes a line in the rclone config, where a line break would add options of its own.
  validates :endpoint, :region, :access_key_id, :secret_access_key,
    format: { without: /[[:cntrl:]]/, message: "can't contain line breaks or control characters" }
  validates :endpoint, presence: true, if: -> { cloudflare_r2? || s3_compatible? }

  # Whether an unsaved change makes rclone send the credentials somewhere else.
  def destination_changed?
    provider_type_changed? || endpoint.presence != endpoint_was.presence
  end

  def provider_type_name
    PROVIDER_TYPES[provider_type.to_sym]
  end
end
