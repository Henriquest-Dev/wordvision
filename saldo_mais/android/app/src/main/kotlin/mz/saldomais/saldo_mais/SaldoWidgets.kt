package mz.saldomais.saldo_mais

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Cor da aba de estado: verde (dentro), amarelo (acima de 80%), vermelho (passou). */
private fun corEstado(estado: Int): Int = when (estado) {
    2 -> Color.parseColor("#C62828")
    1 -> Color.parseColor("#F9A825")
    else -> Color.parseColor("#2E7D32")
}

/** Preenche a parte comum: "Podes gastar hoje" e saldo do mês. Tocar abre o app. */
private fun preencherTopo(context: Context, views: RemoteViews, dados: SharedPreferences) {
    views.setTextViewText(R.id.w_valor, dados.getString("podes_gastar", "— MT"))
    views.setTextViewText(R.id.w_sub, dados.getString("podes_sub", "Abre o Saldo+"))
    views.setTextViewText(R.id.w_saldo, dados.getString("saldo_mes", ""))
    views.setInt(R.id.w_estado, "setBackgroundColor", corEstado(dados.getInt("estado", 0)))
    val abrir = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("saldomais://abrir"))
    views.setOnClickPendingIntent(R.id.w_topo, abrir)
}

/** Widget pequeno: "Podes gastar hoje: X MT" + saldo do mês. */
class SaldoWidgetPequeno : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_pequeno)
            preencherTopo(context, views, widgetData)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/** Widget médio: o anterior + 4 botões rápidos. */
class SaldoWidgetMedio : HomeWidgetProvider() {
    private val botoes = intArrayOf(R.id.w_btn0, R.id.w_btn1, R.id.w_btn2, R.id.w_btn3)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_medio)
            preencherTopo(context, views, widgetData)
            for (i in 0 until 4) {
                val rotulo = widgetData.getString("btn${i}_rotulo", "") ?: ""
                val botaoId = widgetData.getInt("btn${i}_id", 0)
                val internet = widgetData.getBoolean("btn${i}_net", false)
                if (rotulo.isEmpty() || botaoId == 0) {
                    views.setViewVisibility(botoes[i], View.INVISIBLE)
                    continue
                }
                views.setViewVisibility(botoes[i], View.VISIBLE)
                views.setTextViewText(botoes[i], rotulo)
                // Internet abre o app (motivo obrigatório e Modo Pausa);
                // os restantes registam em segundo plano, sem abrir o app.
                val intent = if (internet) {
                    HomeWidgetLaunchIntent.getActivity(
                        context, MainActivity::class.java, Uri.parse("saldomais://internet?botao=$botaoId"))
                } else {
                    HomeWidgetBackgroundIntent.getBroadcast(
                        context, Uri.parse("saldomais://registar?botao=$botaoId"))
                }
                views.setOnClickPendingIntent(botoes[i], intent)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
