require "rails_helper"

RSpec.describe EmailService do
  describe ".send_order_confirmation" do
    let(:order) { double("order", id: 123, order_number: "123", customer_email: "customer@example.com") }

    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("RESEND_API_KEY").and_return("test-only")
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
end
