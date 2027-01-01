<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\SyncRecord;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SyncController extends Controller
{
    private const COLLECTIONS = [
        'tasqs',
        'tasq_items',
        'calqnotes',
        'game_saves',
        'app_state',
    ];

    public function __invoke(Request $request)
    {
        $validated = $request->validate($this->rules());
        $userId = $request->user()->getKey();

        $cloudData = DB::transaction(function () use ($validated, $userId): array {
            User::query()->whereKey($userId)->lockForUpdate()->firstOrFail();

            foreach (self::COLLECTIONS as $collection) {
                foreach ($validated['data'][$collection] as $record) {
                    $existing = SyncRecord::query()
                        ->where('user_id', $userId)
                        ->where('collection', $collection)
                        ->where('record_id', $record['id'])
                        ->lockForUpdate()
                        ->first();
                    $updatedAt = CarbonImmutable::parse($record['updated_at'])->utc();

                    if ($existing !== null && ! $updatedAt->greaterThan($existing->updated_at)) {
                        continue;
                    }

                    if ($existing === null) {
                        SyncRecord::query()->create([
                            'user_id' => $userId,
                            'collection' => $collection,
                            'record_id' => $record['id'],
                            'payload' => $record,
                            'updated_at' => $updatedAt,
                            'created_at' => now(),
                        ]);
                    } else {
                        $existing->forceFill([
                            'payload' => $record,
                            'updated_at' => $updatedAt,
                        ])->save();
                    }
                }
            }

            $records = SyncRecord::query()
                ->where('user_id', $userId)
                ->get();
            $data = array_fill_keys(self::COLLECTIONS, []);
            foreach ($records as $record) {
                $data[$record->collection][] = $record->payload;
            }

            return $data;
        });

        return response()->json([
            'data' => $cloudData,
            'synced_at' => now()->toIso8601String(),
        ]);
    }

    private function rules(): array
    {
        return [
            'data' => ['required', 'array:tasqs,tasq_items,calqnotes,game_saves,app_state'],

            'data.tasqs' => ['present', 'array', 'max:2000'],
            'data.tasqs.*' => ['required', 'array:id,title,created_at,updated_at,deleted_at'],
            'data.tasqs.*.id' => ['required', 'string', 'max:36'],
            'data.tasqs.*.title' => ['required', 'string', 'max:200'],
            'data.tasqs.*.created_at' => ['required', 'date'],
            'data.tasqs.*.updated_at' => ['required', 'date'],
            'data.tasqs.*.deleted_at' => ['nullable', 'date'],

            'data.tasq_items' => ['present', 'array', 'max:10000'],
            'data.tasq_items.*' => ['required', 'array:id,tasq_id,row_no,description,is_completed,created_at,updated_at,deleted_at'],
            'data.tasq_items.*.id' => ['required', 'string', 'max:36'],
            'data.tasq_items.*.tasq_id' => ['required', 'string', 'max:36'],
            'data.tasq_items.*.row_no' => ['required', 'integer', 'min:1'],
            'data.tasq_items.*.description' => ['present', 'string', 'max:10000'],
            'data.tasq_items.*.is_completed' => ['required', 'boolean'],
            'data.tasq_items.*.created_at' => ['required', 'date'],
            'data.tasq_items.*.updated_at' => ['required', 'date'],
            'data.tasq_items.*.deleted_at' => ['nullable', 'date'],

            'data.calqnotes' => ['present', 'array', 'max:5000'],
            'data.calqnotes.*' => ['required', 'array:id,content,created_at,updated_at,deleted_at'],
            'data.calqnotes.*.id' => ['required', 'string', 'max:36'],
            'data.calqnotes.*.content' => ['present', 'string', 'max:500000'],
            'data.calqnotes.*.created_at' => ['required', 'date'],
            'data.calqnotes.*.updated_at' => ['required', 'date'],
            'data.calqnotes.*.deleted_at' => ['nullable', 'date'],

            'data.game_saves' => ['present', 'array', 'max:100'],
            'data.game_saves.*' => ['required', 'array:id,game_key,state_json,score,high_score,created_at,updated_at,deleted_at'],
            'data.game_saves.*.id' => ['required', 'string', 'max:36'],
            'data.game_saves.*.game_key' => ['required', 'string', 'max:100'],
            'data.game_saves.*.state_json' => ['required', 'json', 'max:500000'],
            'data.game_saves.*.score' => ['required', 'integer', 'min:0'],
            'data.game_saves.*.high_score' => ['required', 'integer', 'min:0'],
            'data.game_saves.*.created_at' => ['required', 'date'],
            'data.game_saves.*.updated_at' => ['required', 'date'],
            'data.game_saves.*.deleted_at' => ['nullable', 'date'],

            'data.app_state' => ['required', 'array', 'size:1'],
            'data.app_state.*' => ['required', 'array:id,updated_at,data'],
            'data.app_state.*.id' => ['required', 'in:snapshot'],
            'data.app_state.*.updated_at' => ['required', 'date'],
            'data.app_state.*.data' => ['required', 'array:recent_items,theme_mode,sqripture_version,sqripture_book,sqripture_chapter,sqripture_font_size,sqripture_serif,sqripture_bookmarks'],
            'data.app_state.*.data.recent_items' => ['nullable', 'string', 'max:50000'],
            'data.app_state.*.data.theme_mode' => ['nullable', 'string', 'in:system,light,dark'],
            'data.app_state.*.data.sqripture_version' => ['nullable', 'string', 'max:64'],
            'data.app_state.*.data.sqripture_book' => ['required', 'integer', 'min:0', 'max:200'],
            'data.app_state.*.data.sqripture_chapter' => ['required', 'integer', 'min:0', 'max:200'],
            'data.app_state.*.data.sqripture_font_size' => ['required', 'numeric', 'min:10', 'max:48'],
            'data.app_state.*.data.sqripture_serif' => ['required', 'boolean'],
            'data.app_state.*.data.sqripture_bookmarks' => ['nullable', 'string', 'max:500000'],
        ];
    }
}