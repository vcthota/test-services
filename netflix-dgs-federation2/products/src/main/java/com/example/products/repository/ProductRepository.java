package com.example.products.repository;

import com.example.products.entity.Product;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Objects;

@Repository
public class ProductRepository {
    private final List<Product> allProducts = List.of(
            new Product("UPC001", "Table Fan",            10,  10),
            new Product("UPC002", "Wireless Keyboard",    50,   9),
            new Product("UPC003", "USB-C Hub",            60,  15),
            new Product("UPC004", "Laptop Stand",         35,  20),
            new Product("UPC005", "Mechanical Pencil",    48,   4),
            new Product("UPC006", "Notebook (A5)",        20,   6),
            new Product("UPC007", "4K Monitor",          100,   3),
            new Product("UPC008", "Gaming Headset",      140,   5),
            new Product("UPC009", "HDMI Cable 2m",        28,  12),
            new Product("UPC010", "Webcam 1080p",         56,   9),
            new Product("UPC011", "Ergonomic Chair",     299,  85),
            new Product("UPC012", "Standing Desk Mat",    45,  30),
            new Product("UPC013", "Desk Lamp LED",        38,   7),
            new Product("UPC014", "Cable Management Box", 22,  14),
            new Product("UPC015", "Wireless Mouse",       65,   8)
    );

    public List<Product> findAll() {
        return allProducts;
    }

    public Product findByUpc(String upc) {
        return allProducts.stream()
                .filter(p -> Objects.equals(p.getUpc(), upc))
                .findFirst()
                .orElse(null);
    }
}
