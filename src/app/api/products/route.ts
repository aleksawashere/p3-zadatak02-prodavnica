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

// GET /api/products
export async function GET() {
    // ZAHTEV 4: vratiti proizvode sa imenom kategorije, sortirane po nazivu

}
