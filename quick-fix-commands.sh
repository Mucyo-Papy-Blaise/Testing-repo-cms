#!/bin/bash

echo "🔧 Fixing Prisma TypeScript Compilation Errors"
echo "=============================================="

# First, let's check if we're in the right directory
if [ ! -f "package.json" ]; then
    echo "❌ Error: package.json not found. Please run this script from your project root."
    exit 1
fi

echo "📋 Step 1: Update Prisma Schema"
echo "Please manually update your schema.prisma file with the relationships shown in prisma-fixes.md"
echo ""

echo "🔄 Step 2: Regenerate Prisma Client"
npx prisma generate

echo ""
echo "📁 Step 3: Fix Model Name Casing Issues"
echo "Replacing camelCase model names with lowercase versions..."

# Fix portfolio services - replace camelCase with lowercase
find src -name "*.ts" -type f -exec sed -i 's/\.portfolioFeature\./\.portfoliofeature\./g' {} \;
find src -name "*.ts" -type f -exec sed -i 's/\.portfolioItem\./\.portfolioitem\./g' {} \;
find src -name "*.ts" -type f -exec sed -i 's/\.portfolioImage\./\.portfolioimage\./g' {} \;
find src -name "*.ts" -type f -exec sed -i 's/\.portfolioCategory\./\.portfoliocategory\./g' {} \;
find src -name "*.ts" -type f -exec sed -i 's/\.portfolioClient\./\.portfolioclient\./g' {} \;
find src -name "*.ts" -type f -exec sed -i 's/\.companyFeature\./\.companyfeature\./g' {} \;

echo "✅ Model name casing fixed"

echo ""
echo "📊 Step 4: Fix Count Relations"
echo "Replacing 'users' with 'user' in _count selects..."

find src -name "*.ts" -type f -exec sed -i 's/users: true,/user: true,/g' {} \;

echo "✅ Count relations fixed"

echo ""
echo "🔢 Step 5: Fix Status Enum Import"
echo "Please manually update the Status enum imports as shown in prisma-fixes.md"
echo ""

echo "🚀 Step 6: Apply Database Changes"
echo "Choose one of the following commands:"
echo "  npx prisma db push              # For development (direct schema push)"
echo "  npx prisma migrate dev          # For migration-based development"
echo ""

echo "🎯 Step 7: Restart Development Server"
echo "After completing the above steps, restart your server:"
echo "  npm run start:dev"
echo ""

echo "📝 Summary of fixes applied:"
echo "  ✅ Model name casing (camelCase → lowercase)"
echo "  ✅ Count relation fixes (users → user)" 
echo "  📋 Manual: Update Prisma schema with proper relationships"
echo "  📋 Manual: Fix Status enum imports"
echo "  📋 Manual: Apply database changes"
echo ""
echo "🔍 Check prisma-fixes.md for detailed explanations and manual fixes needed."