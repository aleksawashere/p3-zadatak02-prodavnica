import { db } from "@/db";
import { categories } from "@/db/schema";
import { NextResponse } from "next/server";

export interface CategoryDto {
    id: string;
    name: string;
}

// GET /api/categories – sve kategorije, po imenu
export async function GET() {
    const data: CategoryDto[] = await db
        .select({ id: categories.id, name: categories.name })
        .from(categories)
        .orderBy(categories.name);

    return NextResponse.json(data);
}
