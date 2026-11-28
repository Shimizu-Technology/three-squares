require "rails_helper"

RSpec.describe EmailService do
  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("RESEND_API_KEY").and_return("test-only")
  end

  describe ".send_order_confirmation" do
    let(:order) { double("order", id: 123, order_number: "123", customer_email: "customer@example.com") }

    before do
      allow(described_class).to receive(:order_confirmation_html).with(order).and_return("<p>Order</p>")
    end

    it "defaults replies to Shimizu support" do
      allow(ENV).to receive(:[]).with("MAILER_REPLY_TO").and_return(nil)
      expect(Resend::Emails).to receive(:send).with(hash_including(reply_to: "support@shimizu-technology.com")).and_return({ "id" => "test" })

      expect(described_class.send_order_confirmation(order)).to include(success: true)
    end

    it "accepts a configured reply address" do
      allow(ENV).to receive(:[]).with("MAILER_REPLY_TO").and_return("help@example.com")
      expect(Resend::Emails).to receive(:send).with(hash_including(reply_to: "help@example.com")).and_return({ "id" => "test" })

      expect(described_class.send_order_confirmation(order)).to include(success: true)
    end
  end

  it "routes a contact notification to the admin fallback with the customer's reply address" do
    submission = double("submission", email: "customer@example.com", subject: "Question", name: "Customer")
    allow(ENV).to receive(:[]).with("MAILER_REPLY_TO").and_return("help@example.com")
    allow(SiteSetting).to receive(:instance).and_return(instance_double(SiteSetting, order_notification_emails: nil))
    allow(described_class).to receive(:contact_notification_html).with(submission).and_return("<p>Question</p>")
    expect(Resend::Emails).to receive(:send).with(hash_including(
      to: [ "admin@shimizu-technology.com" ], reply_to: "customer@example.com"
    )).and_return({ "id" => "test" })

    expect(described_class.send_contact_notification(submission)).to include(success: true)
  end

  it "preserves configured catering recipients and the customer's reply address" do
    inquiry = double("inquiry", id: 123, contact_email: "customer@example.com", contact_name: "Customer", event_type: "Lunch")
    allow(ENV).to receive(:[]).with("MAILER_REPLY_TO").and_return("help@example.com")
    settings = instance_double(SiteSetting, order_notification_emails: [ "client@example.com" ])
    allow(SiteSetting).to receive(:instance).and_return(settings)
    allow(described_class).to receive(:catering_inquiry_notification_html).with(inquiry).and_return("<p>Inquiry</p>")
    expect(Resend::Emails).to receive(:send).with(hash_including(
      to: [ "client@example.com" ], reply_to: "customer@example.com"
    )).and_return({ "id" => "test" })

    expect(described_class.send_catering_inquiry_notification(inquiry)).to include(success: true)
  end
end
