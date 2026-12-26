import { boolean, integer, pgTable, timestamp, uuid, varchar } from "drizzle-orm/pg-core";

// kategorije – postoje u pripremi
export const categories = pgTable("categories", {
    id: uuid().primaryKey().defaultRandom(),
    name: varchar({ length: 100 }).notNull(),
    createdAt: timestamp("created_at").defaultNow(),
});

// products: tabela za zahtev 3
export const products = pgTable("products", {
    id: uuid().primaryKey().defaultRandom(),
    // ZAHTEV 3: kolone name, price, inStock, categoryId i createdAt
});
