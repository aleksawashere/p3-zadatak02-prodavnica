import { db } from "@/db";
import { categories, products } from "@/db/schema";
import { eq } from "drizzle-orm";
import { NextResponse } from "next/server";

export interface ProductDto {
    id: string;
    name: string;
    price: number;
    inStock: boolean;
    category: string;
}

// GET /api/products – svi proizvodi sa imenom kategorije, po nazivu
export async function GET() {
    const data: ProductDto[] = await db
        .select({
            id: products.id,
            name: products.name,
            price: products.price,
            inStock: products.inStock,
            category: categories.name,
        })
        .from(products)
        .innerJoin(categories, eq(products.categoryId, categories.id))
        .orderBy(products.name);

    return NextResponse.json(data);
}
