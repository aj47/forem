FactoryBot.define do
  factory :collaboration_request do
    association :requester, factory: :user
    association :article
    message { "I'd love to collaborate on this article. I have experience in this topic." }
    status { "pending" }
    expires_at { 30.days.from_now }

    trait :accepted do
      status { "accepted" }
      responded_at { Time.current }
    end

    trait :rejected do
      status { "rejected" }
      responded_at { Time.current }
    end

    trait :expired do
      status { "expired" }
      expires_at { 1.day.ago }
    end

    trait :with_subforem do
      association :subforem
    end

    trait :without_message do
      message { nil }
    end
  end
end
