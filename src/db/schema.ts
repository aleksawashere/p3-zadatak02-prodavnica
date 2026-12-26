import { boolean, integer, pgTable, timestamp, uuid, varchar } from "drizzle-orm/pg-core";

// kategorije – postoje u pripremi
export const categories = pgTable("categories", {
    id: uuid().primaryKey().defaultRandom(),
    name: varchar({ length: 100 }).notNull(),
    createdAt: timestamp("created_at").defaultNow(),
});

// proizvodi – svaki proizvod pripada jednoj kategoriji
export const products = pgTable("products", {
    id: uuid().primaryKey().defaultRandom(),
    name: varchar({ length: 150 }).notNull(),
    price: integer().notNull(),
    inStock: boolean("in_stock").default(true).notNull(),
    categoryId: uuid("category_id").references(() => categories.id).notNull(),
    createdAt: timestamp("created_at").defaultNow(),
});
