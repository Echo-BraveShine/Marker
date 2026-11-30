# fastlane 2.242.0 queries review details even when no attachment is supplied.
# First releases may have no review-details resource ("No data"). These lanes
# update listing assets only, so preserve attachments unless explicitly provided.
require 'deliver/upload_metadata'

module MarkerPreserveReviewAttachments
  private

  def review_attachment_file(version)
    return if options[:app_review_attachment_file].nil?

    super
  end
end

unless Deliver::UploadMetadata.ancestors.include?(MarkerPreserveReviewAttachments)
  Deliver::UploadMetadata.prepend(MarkerPreserveReviewAttachments)
end
