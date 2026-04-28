package com.example.reviews.repository;

import com.example.reviews.entity.Review;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;

@Repository
public class ReviewRepository {
    private final List<Review> allReviews = List.of(
            // UPC001 – Table Fan
            new Review("f29c564f-842b-4d8b-ad1c-e4b5f8ab5ece", "Works great for summer!",         "UPC001", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("931e924a-9fc9-4a99-a1f7-9dab511e222d", "Too noisy for my taste",           "UPC001", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("2e2e662e-8e11-4993-8542-6bc93c66556a", "Broke after one month",            "UPC001", "c084ec68-6294-4ff2-a84b-a7cfd0b7b2b4", "james"),
            new Review("aa000001-0000-0000-0000-000000000001", "Perfect size for my desk",         "UPC001", "d1a2b3c4-0001-0001-0001-000000000001", "alice"),
            // UPC002 – Wireless Keyboard
            new Review("98ab732e-8c7b-4ccb-a840-322765bfe0f6", "Typing feels amazing",             "UPC002", "c084ec68-6294-4ff2-a84b-a7cfd0b7b2b4", "james"),
            new Review("aa000002-0000-0000-0000-000000000002", "Battery life could be better",    "UPC002", "d1a2b3c4-0001-0001-0001-000000000002", "bob"),
            new Review("aa000003-0000-0000-0000-000000000003", "Excellent build quality",         "UPC002", "d1a2b3c4-0001-0001-0001-000000000003", "carol"),
            // UPC003 – USB-C Hub
            new Review("a69b8ae2-a552-44ee-8a05-0512b4f26364", "All ports work perfectly",        "UPC003", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("aa000004-0000-0000-0000-000000000004", "Runs a bit hot under load",       "UPC003", "d1a2b3c4-0001-0001-0001-000000000004", "dave"),
            // UPC004 – Laptop Stand
            new Review("1f70c59c-948f-4764-8c8f-4bfbd3ed05a5", "Decent but wobbles a little",    "UPC004", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("aa000005-0000-0000-0000-000000000005", "Solid and easy to assemble",      "UPC004", "d1a2b3c4-0001-0001-0001-000000000005", "emma"),
            // UPC005 – Mechanical Pencil
            new Review("273f2ab6-99c0-45bc-ba59-90e9fba3dbd4", "Great for sketching",             "UPC005", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("f68cb8b8-0324-4387-bb4a-f79bc8ef6c41", "Refills are easy to find",        "UPC005", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            // UPC006 – Notebook (A5)
            new Review("d46cbfc3-855d-4984-9ba3-f85fe2345291", "Paper is too thin",               "UPC006", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("aa000006-0000-0000-0000-000000000006", "Love the minimalist cover",       "UPC006", "d1a2b3c4-0001-0001-0001-000000000003", "carol"),
            // UPC007 – 4K Monitor
            new Review("d866e8f9-89a0-4660-8104-b4e4cb09c9b1", "Colors look washed out",          "UPC007", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("5976574c-7f4e-4b2f-bdef-657964aa4cfe", "Input lag is noticeable",         "UPC007", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("f86539f2-637c-4dda-90dc-4d9d60207393", "Sharp image, great value",        "UPC007", "c084ec68-6294-4ff2-a84b-a7cfd0b7b2b4", "james"),
            new Review("aa000007-0000-0000-0000-000000000007", "Best monitor I have owned",       "UPC007", "d1a2b3c4-0001-0001-0001-000000000002", "bob"),
            // UPC008 – Gaming Headset
            new Review("8a0b6d91-565d-447d-b775-69220db19891", "Mic cuts out frequently",         "UPC008", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("470bc616-831d-47f1-bea2-ad74c51ad384", "Surround sound is immersive",     "UPC008", "c084ec68-6294-4ff2-a84b-a7cfd0b7b2b4", "james"),
            new Review("aa000008-0000-0000-0000-000000000008", "Very comfortable for long sessions","UPC008", "d1a2b3c4-0001-0001-0001-000000000004", "dave"),
            // UPC009 – HDMI Cable 2m
            new Review("2c66892c-fb19-4ef8-ab33-de44c93aa3a1", "Does the job, nothing special",   "UPC009", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("aa000009-0000-0000-0000-000000000009", "Supports 4K 60Hz without issues", "UPC009", "d1a2b3c4-0001-0001-0001-000000000001", "alice"),
            // UPC010 – Webcam 1080p
            new Review("a2077840-d115-43ba-94d1-d79d2af529a7", "Grainy in low light",             "UPC010", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("aa000010-0000-0000-0000-000000000010", "Plug and play, no drivers needed","UPC010", "d1a2b3c4-0001-0001-0001-000000000005", "emma"),
            // UPC011 – Ergonomic Chair
            new Review("aa000011-0000-0000-0000-000000000011", "Back pain gone after a week",     "UPC011", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("aa000012-0000-0000-0000-000000000012", "Assembly took 3 hours",           "UPC011", "d1a2b3c4-0001-0001-0001-000000000002", "bob"),
            new Review("aa000013-0000-0000-0000-000000000013", "Premium feel, worth every penny", "UPC011", "d1a2b3c4-0001-0001-0001-000000000003", "carol"),
            // UPC012 – Standing Desk Mat
            new Review("aa000014-0000-0000-0000-000000000014", "Relieves fatigue noticeably",     "UPC012", "d1a2b3c4-0001-0001-0001-000000000001", "alice"),
            new Review("aa000015-0000-0000-0000-000000000015", "Slides on hardwood slightly",     "UPC012", "d1a2b3c4-0001-0001-0001-000000000004", "dave"),
            // UPC013 – Desk Lamp LED
            new Review("aa000016-0000-0000-0000-000000000016", "Eye strain reduced significantly","UPC013", "c084ec68-6294-4ff2-a84b-a7cfd0b7b2b4", "james"),
            new Review("aa000017-0000-0000-0000-000000000017", "USB charging port is a bonus",    "UPC013", "d1a2b3c4-0001-0001-0001-000000000005", "emma"),
            // UPC014 – Cable Management Box
            new Review("aa000018-0000-0000-0000-000000000018", "Desk looks super clean now",      "UPC014", "b3e21fe8-7d2b-4ce6-95e5-7a39fa4ad448", "jane"),
            new Review("aa000019-0000-0000-0000-000000000019", "Lid clicks into place nicely",    "UPC014", "d1a2b3c4-0001-0001-0001-000000000003", "carol"),
            // UPC015 – Wireless Mouse
            new Review("aa000020-0000-0000-0000-000000000020", "Smooth tracking on any surface",  "UPC015", "b79dccc1-a0a4-410b-9c83-3c3cec7dc3d5", "john"),
            new Review("aa000021-0000-0000-0000-000000000021", "Scroll wheel feels cheap",        "UPC015", "d1a2b3c4-0001-0001-0001-000000000002", "bob"),
            new Review("aa000022-0000-0000-0000-000000000022", "Great for travel, very light",    "UPC015", "d1a2b3c4-0001-0001-0001-000000000005", "emma")
    );

    public List<Review> findByProductUpc(String productUpc) {
        return allReviews.stream()
                .filter(r -> Objects.equals(r.getProductUpc(), productUpc))
                .collect(Collectors.toList());
    }

    public List<Review> findByAuthorId(String authorId) {
        return allReviews.stream()
                .filter(r -> Objects.equals(r.getAuthorId(), authorId))
                .collect(Collectors.toList());
    }
}
