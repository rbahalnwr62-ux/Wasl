package com.wasl.sudanlife;

import android.app.Activity;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.os.Bundle;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.TextView;

public class MainActivity extends Activity {
    private TextView missionText;
    private TextView hintText;
    private GameView game;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                        | View.SYSTEM_UI_FLAG_LAYOUT_STABLE);

        FrameLayout root = new FrameLayout(this);
        game = new GameView();
        root.addView(game, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT));

        TextView header = new TextView(this);
        header.setText("SUDAN LIFE  •  نموذج لعب أولي");
        header.setTextColor(Color.WHITE);
        header.setTextSize(15);
        header.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
        header.setBackgroundColor(Color.argb(205, 31, 45, 43));
        header.setPadding(dp(16), dp(12), dp(16), dp(12));
        FrameLayout.LayoutParams headerParams = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP);
        headerParams.setMargins(dp(12), dp(12), dp(12), 0);
        root.addView(header, headerParams);

        missionText = new TextView(this);
        missionText.setTextDirection(View.TEXT_DIRECTION_RTL);
        missionText.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
        missionText.setTextColor(Color.WHITE);
        missionText.setTextSize(17);
        missionText.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));

        hintText = new TextView(this);
        hintText.setTextDirection(View.TEXT_DIRECTION_RTL);
        hintText.setGravity(Gravity.RIGHT | Gravity.CENTER_VERTICAL);
        hintText.setTextColor(Color.parseColor("#F2DFC0"));
        hintText.setTextSize(13);

        android.widget.LinearLayout missionCard = new android.widget.LinearLayout(this);
        missionCard.setOrientation(android.widget.LinearLayout.VERTICAL);
        missionCard.setBackgroundColor(Color.argb(215, 31, 45, 43));
        missionCard.setPadding(dp(14), dp(8), dp(14), dp(8));
        missionCard.addView(missionText);
        missionCard.addView(hintText);
        FrameLayout.LayoutParams missionParams = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP);
        missionParams.setMargins(dp(12), dp(68), dp(12), 0);
        root.addView(missionCard, missionParams);

        Button action = new Button(this);
        action.setText("تفاعل");
        action.setTextSize(17);
        action.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                game.performAction();
            }
        });
        FrameLayout.LayoutParams actionParams = new FrameLayout.LayoutParams(
                dp(112), dp(64), Gravity.BOTTOM | Gravity.RIGHT);
        actionParams.setMargins(0, 0, dp(22), dp(24));
        root.addView(action, actionParams);

        game.setMissionListener(new MissionListener() {
            @Override
            public void onMissionChanged(String objective, String hint) {
                missionText.setText(objective);
                hintText.setText(hint);
            }
        });
        setContentView(root);
    }

    private int dp(float value) {
        return (int) (value * getResources().getDisplayMetrics().density + 0.5f);
    }

    private interface MissionListener {
        void onMissionChanged(String objective, String hint);
    }

    private final class GameView extends View {
        private static final float MAP_WIDTH = 2000f;
        private static final float MAP_HEIGHT = 2300f;
        private static final float PICKUP_X = 390f;
        private static final float PICKUP_Y = 1320f;
        private static final float DELIVERY_X = 1580f;
        private static final float DELIVERY_Y = 1050f;
        private static final float BRIDGE_Y = 1170f;
        private static final float BRIDGE_MIN_X = 790f;
        private static final float BRIDGE_MAX_X = 1420f;

        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final RectF rect = new RectF();
        private final float density = getResources().getDisplayMetrics().density;
        private final float worldScale = density * 0.68f;
        private float playerX = PICKUP_X;
        private float playerY = PICKUP_Y;
        private float joystickX;
        private float joystickY;
        private float stickX;
        private float stickY;
        private float moveX;
        private float moveY;
        private long previousFrame;
        private boolean joystickActive;
        private boolean packagePicked;
        private boolean missionComplete;
        private MissionListener missionListener;

        GameView() {
            super(MainActivity.this);
            paint.setTypeface(Typeface.create("sans-serif", Typeface.NORMAL));
        }

        void setMissionListener(MissionListener listener) {
            missionListener = listener;
            updateMissionText();
        }

        void performAction() {
            if (missionComplete) {
                playerX = PICKUP_X;
                playerY = PICKUP_Y;
                packagePicked = false;
                missionComplete = false;
                updateMissionText();
                invalidate();
                return;
            }

            if (!packagePicked && distance(playerX, playerY, PICKUP_X, PICKUP_Y) < 120f) {
                packagePicked = true;
                updateMissionText();
            } else if (packagePicked
                    && distance(playerX, playerY, DELIVERY_X, DELIVERY_Y) < 145f) {
                missionComplete = true;
                updateMissionText();
            } else {
                setMission("اقترب من نقطة المهمة أولًا", "حرّك الشخصية بعصا التحكم على اليسار");
            }
            invalidate();
        }

        private void updateMissionText() {
            if (missionComplete) {
                setMission("أحسنت! أتممت التوصيل", "اضغط «تفاعل» لبدء المهمة من جديد");
            } else if (packagePicked) {
                setMission("سلّم الطرد إلى المقهى في الخرطوم", "اعبر النيل من جهة الجسر");
            } else {
                setMission("استلم الطرد من سوق أم درمان", "اقترب من علامة المهمة واضغط «تفاعل»");
            }
        }

        private void setMission(String objective, String hint) {
            if (missionListener != null) {
                missionListener.onMissionChanged(objective, hint);
            }
        }

        @Override
        protected void onDraw(Canvas canvas) {
            super.onDraw(canvas);
            long now = System.nanoTime();
            float delta = previousFrame == 0 ? 0f : Math.min((now - previousFrame) / 1e9f, 0.04f);
            previousFrame = now;
            updatePlayer(delta);

            canvas.drawColor(Color.rgb(211, 190, 151));
            float visibleWidth = getWidth() / worldScale;
            float visibleHeight = getHeight() / worldScale;
            float cameraX = clamp(playerX - visibleWidth / 2f, 0f, MAP_WIDTH - visibleWidth);
            float cameraY = clamp(playerY - visibleHeight / 2f, 0f, MAP_HEIGHT - visibleHeight);

            canvas.save();
            canvas.scale(worldScale, worldScale);
            canvas.translate(-cameraX, -cameraY);
            drawWorld(canvas);
            drawMissionMarkers(canvas);
            drawPlayer(canvas);
            canvas.restore();
            drawJoystick(canvas);
            postInvalidateDelayed(16);
        }

        private void updatePlayer(float delta) {
            if (delta <= 0f || missionComplete) {
                return;
            }
            float length = (float) Math.sqrt(moveX * moveX + moveY * moveY);
            if (length < 0.08f) {
                return;
            }
            float step = 190f * delta;
            float nextX = clamp(playerX + moveX / length * step, 35f, MAP_WIDTH - 35f);
            float nextY = clamp(playerY + moveY / length * step, 35f, MAP_HEIGHT - 35f);
            if (!isBlockedByWater(nextX, nextY)) {
                playerX = nextX;
                playerY = nextY;
            } else {
                if (!isBlockedByWater(nextX, playerY)) {
                    playerX = nextX;
                }
                if (!isBlockedByWater(playerX, nextY)) {
                    playerY = nextY;
                }
            }
        }

        private boolean isBlockedByWater(float x, float y) {
            if (Math.abs(y - BRIDGE_Y) < 68f
                    && x > BRIDGE_MIN_X && x < BRIDGE_MAX_X) {
                return false;
            }
            return distanceToRiver(x, y, true) < 108f
                    || distanceToRiver(x, y, false) < 112f;
        }

        private float distanceToRiver(float x, float y, boolean blueNile) {
            float x0 = blueNile ? 2020f : 890f;
            float y0 = blueNile ? 250f : 2360f;
            float x1 = blueNile ? 1150f : 1150f;
            float y1 = 990f;
            float c1x = blueNile ? 1710f : 900f;
            float c1y = blueNile ? 390f : 1660f;
            float c2x = blueNile ? 1320f : 1010f;
            float c2y = blueNile ? 790f : 1190f;
            float closest = Float.MAX_VALUE;
            for (int i = 0; i <= 32; i++) {
                float t = i / 32f;
                float inv = 1f - t;
                float px = inv * inv * inv * x0
                        + 3f * inv * inv * t * c1x
                        + 3f * inv * t * t * c2x
                        + t * t * t * x1;
                float py = inv * inv * inv * y0
                        + 3f * inv * inv * t * c1y
                        + 3f * inv * t * t * c2y
                        + t * t * t * y1;
                closest = Math.min(closest, distance(x, y, px, py));
            }
            return closest;
        }

        private void drawWorld(Canvas canvas) {
            paint.setColor(Color.rgb(220, 199, 160));
            canvas.drawRect(0, 0, MAP_WIDTH, MAP_HEIGHT, paint);
            drawRoads(canvas);
            drawRivers(canvas);
            drawBridge(canvas);
            drawBuildings(canvas);
            drawTrees(canvas);
            drawVehicles(canvas);
            drawPeople(canvas);
            drawDistrictLabels(canvas);
        }

        private void drawRoads(Canvas canvas) {
            paint.setStrokeCap(Paint.Cap.ROUND);
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(58f);
            paint.setColor(Color.rgb(126, 111, 91));
            for (float y = 410; y < MAP_HEIGHT; y += 360) {
                line(canvas, 0, y, MAP_WIDTH, y);
            }
            for (float x = 170; x < MAP_WIDTH; x += 390) {
                line(canvas, x, 0, x, MAP_HEIGHT);
            }
            paint.setStrokeWidth(48f);
            paint.setColor(Color.rgb(88, 85, 75));
            line(canvas, 0, BRIDGE_Y, MAP_WIDTH, BRIDGE_Y);
            paint.setStrokeWidth(3f);
            paint.setColor(Color.rgb(232, 213, 163));
            for (float x = 0; x < MAP_WIDTH; x += 60) {
                line(canvas, x, BRIDGE_Y, x + 28, BRIDGE_Y);
            }
            paint.setStyle(Paint.Style.FILL);
        }

        private void drawRivers(Canvas canvas) {
            Path blue = new Path();
            blue.moveTo(2020f, 250f);
            blue.cubicTo(1710f, 390f, 1320f, 790f, 1150f, 990f);
            Path white = new Path();
            white.moveTo(890f, 2360f);
            white.cubicTo(900f, 1660f, 1010f, 1190f, 1150f, 990f);

            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeCap(Paint.Cap.ROUND);
            paint.setStrokeWidth(232f);
            paint.setColor(Color.rgb(137, 124, 101));
            canvas.drawPath(blue, paint);
            canvas.drawPath(white, paint);
            paint.setStrokeWidth(210f);
            paint.setColor(Color.rgb(48, 129, 151));
            canvas.drawPath(blue, paint);
            canvas.drawPath(white, paint);
            paint.setStrokeWidth(3f);
            paint.setColor(Color.argb(75, 235, 239, 218));
            canvas.drawPath(blue, paint);
            canvas.drawPath(white, paint);
            paint.setStyle(Paint.Style.FILL);
        }

        private void drawBridge(Canvas canvas) {
            paint.setColor(Color.rgb(100, 94, 79));
            canvas.drawRect(BRIDGE_MIN_X, BRIDGE_Y - 36f, BRIDGE_MAX_X, BRIDGE_Y + 36f, paint);
            paint.setColor(Color.rgb(197, 181, 145));
            canvas.drawRect(BRIDGE_MIN_X, BRIDGE_Y - 27f, BRIDGE_MAX_X, BRIDGE_Y - 20f, paint);
            canvas.drawRect(BRIDGE_MIN_X, BRIDGE_Y + 20f, BRIDGE_MAX_X, BRIDGE_Y + 27f, paint);
            paint.setStrokeWidth(3f);
            paint.setColor(Color.rgb(241, 220, 170));
            for (float x = BRIDGE_MIN_X; x < BRIDGE_MAX_X; x += 45f) {
                line(canvas, x, BRIDGE_Y, x + 22f, BRIDGE_Y);
            }
            paint.setStyle(Paint.Style.FILL);
        }

        private void drawBuildings(Canvas canvas) {
            int[] walls = {
                    Color.rgb(190, 151, 110), Color.rgb(205, 179, 139),
                    Color.rgb(171, 142, 112), Color.rgb(219, 194, 157),
                    Color.rgb(185, 169, 139)
            };
            for (int row = 0; row < 14; row++) {
                for (int col = 0; col < 12; col++) {
                    float x = 55f + col * 158f + ((row % 2) * 35f);
                    float y = 80f + row * 155f;
                    if (x > MAP_WIDTH - 140 || y > MAP_HEIGHT - 130
                            || Math.abs(y - BRIDGE_Y) < 105f
                            || distanceToRiver(x + 55f, y + 45f, true) < 175f
                            || distanceToRiver(x + 55f, y + 45f, false) < 175f) {
                        continue;
                    }
                    float width = 90f + ((row * 17 + col * 13) % 35);
                    float height = 68f + ((row * 11 + col * 19) % 34);
                    rect.set(x, y, x + width, y + height);
                    paint.setColor(Color.argb(35, 40, 35, 24));
                    rect.offset(8f, 9f);
                    canvas.drawRoundRect(rect, 5f, 5f, paint);
                    rect.offset(-8f, -9f);
                    paint.setColor(walls[(row * 3 + col) % walls.length]);
                    canvas.drawRoundRect(rect, 5f, 5f, paint);
                    paint.setColor(Color.rgb(116, 87, 60));
                    canvas.drawRect(x + width * 0.4f, y + height * 0.38f,
                            x + width * 0.57f, y + height, paint);
                    paint.setColor(Color.rgb(102, 139, 137));
                    canvas.drawRect(x + 12f, y + 13f, x + 25f, y + 28f, paint);
                    canvas.drawRect(x + width - 27f, y + 13f,
                            x + width - 14f, y + 28f, paint);
                }
            }
        }

        private void drawTrees(Canvas canvas) {
            for (int i = 0; i < 38; i++) {
                float x = 90f + (i * 223f) % 1800f;
                float y = 120f + (i * 317f) % 2040f;
                if (Math.abs(y - BRIDGE_Y) < 100f
                        || distanceToRiver(x, y, true) < 155f
                        || distanceToRiver(x, y, false) < 155f) {
                    continue;
                }
                paint.setColor(Color.rgb(119, 105, 75));
                canvas.drawRect(x - 4f, y, x + 4f, y + 24f, paint);
                paint.setColor(i % 3 == 0 ? Color.rgb(87, 112, 72) : Color.rgb(105, 126, 78));
                canvas.drawCircle(x, y, 22f, paint);
                paint.setColor(Color.argb(100, 217, 198, 155));
                canvas.drawCircle(x - 5f, y - 6f, 8f, paint);
            }
        }

        private void drawVehicles(Canvas canvas) {
            drawCar(canvas, 660f, BRIDGE_Y - 13f, Color.rgb(199, 165, 73));
            drawCar(canvas, 1015f, BRIDGE_Y + 13f, Color.rgb(205, 207, 197));
            drawCar(canvas, 1450f, 770f, Color.rgb(187, 92, 63));
        }

        private void drawCar(Canvas canvas, float x, float y, int color) {
            rect.set(x - 28f, y - 13f, x + 28f, y + 13f);
            paint.setColor(Color.rgb(54, 51, 44));
            canvas.drawRoundRect(rect, 8f, 8f, paint);
            rect.set(x - 24f, y - 10f, x + 24f, y + 10f);
            paint.setColor(color);
            canvas.drawRoundRect(rect, 7f, 7f, paint);
            paint.setColor(Color.rgb(91, 132, 139));
            canvas.drawRect(x - 7f, y - 8f, x + 10f, y + 8f, paint);
        }

        private void drawPeople(Canvas canvas) {
            drawPerson(canvas, 470f, 1285f, Color.rgb(236, 228, 205));
            drawPerson(canvas, 1480f, 990f, Color.rgb(190, 91, 62));
            drawPerson(canvas, 350f, 1150f, Color.rgb(94, 113, 90));
            drawPerson(canvas, 1650f, 1170f, Color.rgb(221, 209, 179));
        }

        private void drawPerson(Canvas canvas, float x, float y, int clothes) {
            paint.setColor(Color.argb(45, 25, 28, 22));
            canvas.drawOval(x - 12f, y + 14f, x + 12f, y + 21f, paint);
            paint.setColor(clothes);
            rect.set(x - 9f, y - 1f, x + 9f, y + 19f);
            canvas.drawRoundRect(rect, 6f, 6f, paint);
            paint.setColor(Color.rgb(88, 60, 44));
            canvas.drawCircle(x, y - 8f, 7f, paint);
        }

        private void drawDistrictLabels(Canvas canvas) {
            text(canvas, "OMDURMAN", 250f, 1580f, 30f, Color.rgb(105, 86, 62), true);
            text(canvas, "KHARTOUM", 1450f, 890f, 30f, Color.rgb(105, 86, 62), true);
            text(canvas, "BAHRI", 1520f, 380f, 26f, Color.rgb(105, 86, 62), true);
            text(canvas, "NILE", 1200f, 1350f, 20f, Color.rgb(228, 237, 215), true);
        }

        private void drawMissionMarkers(Canvas canvas) {
            float markerX = packagePicked ? DELIVERY_X : PICKUP_X;
            float markerY = packagePicked ? DELIVERY_Y : PICKUP_Y;
            float pulse = 35f + (float) Math.sin(System.nanoTime() / 250000000.0) * 5f;
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(7f);
            paint.setColor(Color.argb(100, 245, 184, 67));
            canvas.drawCircle(markerX, markerY, pulse + 14f, paint);
            paint.setStrokeWidth(5f);
            paint.setColor(Color.rgb(248, 179, 59));
            canvas.drawCircle(markerX, markerY, pulse, paint);
            paint.setStyle(Paint.Style.FILL);
            paint.setColor(Color.rgb(248, 179, 59));
            canvas.drawCircle(markerX, markerY, 8f, paint);
            text(canvas, packagePicked ? "CAFE" : "MARKET", markerX, markerY - 53f,
                    18f, Color.WHITE, true);
        }

        private void drawPlayer(Canvas canvas) {
            paint.setColor(Color.argb(55, 30, 26, 19));
            canvas.drawOval(playerX - 18f, playerY + 16f, playerX + 18f, playerY + 26f, paint);
            paint.setColor(Color.rgb(244, 235, 211));
            rect.set(playerX - 13f, playerY - 5f, playerX + 13f, playerY + 25f);
            canvas.drawRoundRect(rect, 8f, 8f, paint);
            paint.setColor(Color.rgb(126, 91, 62));
            canvas.drawCircle(playerX, playerY - 13f, 10f, paint);
            paint.setColor(Color.rgb(53, 65, 56));
            canvas.drawArc(playerX - 11f, playerY - 23f, playerX + 11f, playerY - 2f,
                    180f, 180f, true, paint);
            paint.setColor(Color.rgb(255, 242, 207));
            canvas.drawCircle(playerX - 3f, playerY - 14f, 1.4f, paint);
            canvas.drawCircle(playerX + 3f, playerY - 14f, 1.4f, paint);
        }

        private void drawJoystick(Canvas canvas) {
            if (joystickX == 0f) {
                joystickX = getWidth() * 0.18f;
                joystickY = getHeight() * 0.79f;
            }
            float radius = 58f * density;
            paint.setColor(Color.argb(74, 30, 45, 42));
            canvas.drawCircle(joystickX, joystickY, radius, paint);
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(2f * density);
            paint.setColor(Color.argb(150, 255, 255, 255));
            canvas.drawCircle(joystickX, joystickY, radius, paint);
            paint.setStyle(Paint.Style.FILL);
            float thumbX = joystickActive ? stickX : joystickX;
            float thumbY = joystickActive ? stickY : joystickY;
            paint.setColor(Color.argb(180, 238, 226, 197));
            canvas.drawCircle(thumbX, thumbY, radius * 0.34f, paint);
        }

        @Override
        public boolean onTouchEvent(MotionEvent event) {
            int action = event.getActionMasked();
            int index = event.getActionIndex();
            float x = event.getX(index);
            float y = event.getY(index);
            if (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_POINTER_DOWN) {
                if (x < getWidth() * 0.52f && y > getHeight() * 0.55f) {
                    joystickActive = true;
                    updateJoystick(x, y);
                    return true;
                }
                return true;
            }
            if (action == MotionEvent.ACTION_MOVE && joystickActive) {
                int pointer = event.findPointerIndex(event.getPointerId(index));
                if (pointer >= 0) {
                    updateJoystick(event.getX(pointer), event.getY(pointer));
                }
                return true;
            }
            if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP
                    || action == MotionEvent.ACTION_CANCEL) {
                joystickActive = false;
                moveX = 0f;
                moveY = 0f;
                invalidate();
                return true;
            }
            return true;
        }

        private void updateJoystick(float x, float y) {
            if (joystickX == 0f) {
                joystickX = getWidth() * 0.18f;
                joystickY = getHeight() * 0.79f;
            }
            float dx = x - joystickX;
            float dy = y - joystickY;
            float max = 68f * density;
            float length = (float) Math.sqrt(dx * dx + dy * dy);
            if (length > max) {
                dx = dx / length * max;
                dy = dy / length * max;
            }
            stickX = joystickX + dx;
            stickY = joystickY + dy;
            moveX = dx / max;
            moveY = dy / max;
            invalidate();
        }

        private void line(Canvas canvas, float x1, float y1, float x2, float y2) {
            canvas.drawLine(x1, y1, x2, y2, paint);
        }

        private void text(Canvas canvas, String value, float x, float y, float size,
                          int color, boolean centered) {
            paint.setStyle(Paint.Style.FILL);
            paint.setTextSize(size);
            paint.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
            paint.setTextAlign(centered ? Paint.Align.CENTER : Paint.Align.LEFT);
            paint.setColor(color);
            canvas.drawText(value, x, y, paint);
            paint.setTextAlign(Paint.Align.LEFT);
        }

        private float distance(float x1, float y1, float x2, float y2) {
            float dx = x1 - x2;
            float dy = y1 - y2;
            return (float) Math.sqrt(dx * dx + dy * dy);
        }

        private float clamp(float value, float min, float max) {
            return Math.max(min, Math.min(max, value));
        }
    }
}
