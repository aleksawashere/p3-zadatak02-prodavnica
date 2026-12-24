import { CategoryDto } from "@/app/api/categories/route";
import Link from "next/link";

export default async function Home() {
    const res = await fetch(`${process.env.API_URL}/api/categories`, { cache: "no-store" });
    const categories = (await res.json()) as CategoryDto[];

    return (
        <main className="mx-auto max-w-3xl p-6">
            <h1 className="mb-2 text-2xl font-bold">Prodavnica</h1>
            <p className="mb-3 text-gray-600">Kategorije:</p>
            <ul className="mb-6 flex flex-wrap gap-2">
                {categories.map((c) => (
                    <li key={c.id} className="rounded bg-gray-100 px-3 py-1">{c.name}</li>
                ))}
            </ul>
            <Link href="/proizvodi" className="text-indigo-600 hover:underline">Proizvodi →</Link>
        </main>
    );
}
